import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../models/account_model.dart';
import '../../models/category_model.dart';
import '../../models/recurring_model.dart';
import '../../models/transaction_model.dart';
import '../../models/savings_goal_model.dart';
import '../logic/recurrence.dart';

class DbHelper {
  static final DbHelper instance = DbHelper._init();

  /// Versi skema database. Naikkan angka ini setiap ada perubahan tabel/kolom,
  /// lalu tambahkan langkah migrasinya di [_migrateTo] DAN perbarui [_createDB]
  /// agar instalasi baru langsung memakai skema terbaru.
  static const int schemaVersion = 4;

  /// Tabel & kolom yang ikut dalam backup/restore (urutan = urutan restore).
  static const Map<String, List<String>> _backupColumns = {
    'accounts': ['id', 'name', 'emoji', 'opening_balance'],
    'transactions': ['id', 'title', 'amount', 'type', 'category_id', 'date', 'note', 'account_id'],
    'transfers': ['id', 'from_account_id', 'to_account_id', 'amount', 'date', 'note'],
    'savings_goals': ['id', 'title', 'target_amount', 'current_amount', 'emoji', 'target_date'],
    'categories': ['id', 'name', 'type', 'icon_key', 'color', 'archived'],
    'category_budgets': ['category_id', 'amount'],
    'recurring': ['id', 'title', 'amount', 'type', 'category_id', 'account_id', 'frequency', 'next_date', 'anchor_day', 'active'],
    // Foto struk disimpan sebagai base64 di file backup.
    'receipts': ['transaction_id', 'image'],
    'settings': ['key', 'value'],
  };

  /// Pengaturan yang hanya berlaku di HP ini: tidak ikut backup dan tidak tertimpa saat memulihkan.
  /// `user_pin` adalah sisa versi lama (PIN tanpa diacak) dan selalu dibuang.
  static const Set<String> deviceOnlySettings = {
    'lock_pin_hash', 'lock_pin_salt', 'lock_biometric', 'lock_fails', 'lock_until', 'user_pin',
    'biometric_enabled', 'notif_enabled',
  };

  static List<String> get backupTables => _backupColumns.keys.toList();
  static Database? _database;

  DbHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('finlix.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    String path;
    if (kIsWeb) {
      path = filePath;
    } else {
      final dbPath = await getDatabasesPath();
      path = join(dbPath, filePath);
    }

    return await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onCreate: _createDB,
        onUpgrade: _onUpgrade,
        onOpen: (db) async {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS settings (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
        },
      ),
    );
  }

  /// Menjalankan migrasi bertahap, mis. v1 -> v2 -> v3, tanpa menghapus data.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    for (var version = oldVersion + 1; version <= newVersion; version++) {
      await _migrateTo(db, version);
    }
  }

  /// Langkah migrasi per versi. Tambahkan blok `if (version == N)` baru
  /// setiap kali [schemaVersion] dinaikkan.
  Future<void> _migrateTo(Database db, int version) async {
    debugPrint('DbHelper: migrasi skema ke v$version');
    if (version == 2) {
      // Multi-dompet: tabel dompet & transfer, transaksi lama masuk dompet utama.
      await _createAccountTables(db);
      await db.execute('ALTER TABLE transactions ADD COLUMN account_id INTEGER');
      final id = await db.insert('accounts', _defaultAccountMap());
      await db.update('transactions', {'account_id': id});
    }
    if (version == 3) {
      // Kategori buatan sendiri, budget per kategori, transaksi berulang.
      await _createPlanningTables(db);
    }
    if (version == 4) {
      await _createReceiptTable(db);
    }
  }

  /// Foto struk, satu per transaksi. Dipisah dari `transactions` supaya daftar tetap ringan.
  Future<void> _createReceiptTable(Database db) => db.execute('''
      CREATE TABLE IF NOT EXISTS receipts (
        transaction_id INTEGER PRIMARY KEY,
        image BLOB NOT NULL
      )
    ''');

  static Map<String, Object?> _defaultAccountMap() => {
        'name': 'Dompet Utama',
        'emoji': '👛',
        'opening_balance': 0.0,
      };

  Future<void> _createAccountTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        emoji TEXT NOT NULL,
        opening_balance REAL NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS transfers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        from_account_id INTEGER NOT NULL,
        to_account_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        note TEXT
      )
    ''');
  }

  Future<void> _createPlanningTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        color INTEGER NOT NULL,
        archived INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS category_budgets (
        category_id TEXT PRIMARY KEY,
        amount REAL NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS recurring (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        type TEXT NOT NULL,
        category_id TEXT NOT NULL,
        account_id INTEGER,
        frequency TEXT NOT NULL,
        next_date TEXT NOT NULL,
        anchor_day INTEGER NOT NULL,
        active INTEGER NOT NULL DEFAULT 1
      )
    ''');
  }

  Future<void> _createDB(Database db, int version) async {
    // Transactions Table
    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        type TEXT NOT NULL,
        category_id TEXT NOT NULL,
        date TEXT NOT NULL,
        note TEXT,
        account_id INTEGER
      )
    ''');

    // Accounts & Transfers (multi-dompet) + dompet utama bawaan
    await _createAccountTables(db);
    await db.insert('accounts', _defaultAccountMap());
    await _createPlanningTables(db);
    await _createReceiptTable(db);

    // Savings Goals Table
    await db.execute('''
      CREATE TABLE savings_goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        target_amount REAL NOT NULL,
        current_amount REAL NOT NULL,
        emoji TEXT NOT NULL,
        target_date TEXT
      )
    ''');

    // Settings Table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  // --- Transactions CRUD ---
  Future<int> insertTransaction(TransactionModel transaction) async {
    final db = await instance.database;
    final map = transaction.toMap();
    map['account_id'] ??= await getDefaultAccountId();
    return await db.insert('transactions', map);
  }

  Future<List<TransactionModel>> getAllTransactions() async {
    final db = await instance.database;
    final result = await db.query('transactions', orderBy: 'date DESC');
    return result.map((json) => TransactionModel.fromMap(json)).toList();
  }

  // Delete a transaction by its id.
  Future<int> deleteTransaction(int id) async {
    final db = await instance.database;
    return await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  // Update an existing transaction.
  Future<int> updateTransaction(TransactionModel transaction) async {
    final db = await instance.database;
    return await db.update(
      'transactions',
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  // --- Foto struk ---

  /// Transaksi mana saja yang punya foto struk.
  Future<Set<int>> getReceiptIds() async {
    final db = await instance.database;
    final rows = await db.query('receipts', columns: ['transaction_id']);
    return {for (final r in rows) r['transaction_id'] as int};
  }

  Future<Uint8List?> getReceipt(int transactionId) async {
    final db = await instance.database;
    final rows = await db.query(
      'receipts',
      columns: ['image'],
      where: 'transaction_id = ?',
      whereArgs: [transactionId],
    );
    return rows.isEmpty ? null : Uint8List.fromList(rows.first['image'] as List<int>);
  }

  /// Menyimpan foto struk; null menghapusnya.
  Future<void> setReceipt(int transactionId, Uint8List? image) async {
    final db = await instance.database;
    if (image == null) {
      await db.delete('receipts', where: 'transaction_id = ?', whereArgs: [transactionId]);
      return;
    }
    await db.insert(
      'receipts',
      {'transaction_id': transactionId, 'image': image},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Membuang foto milik transaksi yang sudah dihapus. Dijalankan saat aplikasi dibuka, bukan saat
  /// menghapus, supaya "Urungkan" mengembalikan transaksi lengkap dengan fotonya.
  Future<void> purgeOrphanReceipts() async {
    final db = await instance.database;
    await db.delete('receipts', where: 'transaction_id NOT IN (SELECT id FROM transactions)');
  }

  // --- Accounts (multi-dompet) ---

  Future<List<AccountModel>> getAccounts() async {
    final db = await instance.database;
    final rows = await db.query('accounts', orderBy: 'id ASC');
    return rows.map((r) => AccountModel.fromMap(r)).toList();
  }

  /// Id dompet utama (dompet dengan id terkecil). Dibuat bila belum ada.
  Future<int> getDefaultAccountId() async {
    final db = await instance.database;
    final res = await db.rawQuery('SELECT MIN(id) AS id FROM accounts');
    final id = res.first['id'] as int?;
    if (id != null) return id;
    return await db.insert('accounts', _defaultAccountMap());
  }

  Future<int> insertAccount(AccountModel account) async {
    final db = await instance.database;
    return await db.insert('accounts', account.toMap());
  }

  Future<void> updateAccount(AccountModel account) async {
    final db = await instance.database;
    await db.update('accounts', account.toMap(), where: 'id = ?', whereArgs: [account.id]);
  }

  /// Menghapus dompet. Ditolak bila dompet terakhir atau masih punya
  /// transaksi/transfer (melempar [StateError] berisi alasan).
  Future<void> deleteAccount(int id) async {
    final db = await instance.database;
    final total = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM accounts')) ?? 0;
    if (total <= 1) {
      throw StateError('Dompet terakhir tidak bisa dihapus.');
    }
    final txCount = Sqflite.firstIntValue(await db.rawQuery(
          'SELECT COUNT(*) FROM transactions WHERE account_id = ?', [id],
        )) ??
        0;
    final trCount = Sqflite.firstIntValue(await db.rawQuery(
          'SELECT COUNT(*) FROM transfers WHERE from_account_id = ? OR to_account_id = ?',
          [id, id],
        )) ??
        0;
    if (txCount > 0 || trCount > 0) {
      throw StateError(
        'Dompet ini masih punya $txCount transaksi dan $trCount transfer, jadi tidak bisa dihapus.',
      );
    }
    await db.delete('accounts', where: 'id = ?', whereArgs: [id]);
  }

  /// Saldo tiap dompet = saldo awal + pemasukan - pengeluaran - transfer keluar + transfer masuk.
  Future<Map<int, double>> getAccountBalances() async {
    final db = await instance.database;
    final defaultId = await getDefaultAccountId();
    final balances = <int, double>{};
    for (final a in await getAccounts()) {
      balances[a.id!] = a.openingBalance;
    }
    final txRows = await db.rawQuery(
      'SELECT COALESCE(account_id, ?) AS aid, type, SUM(amount) AS s '
      'FROM transactions GROUP BY aid, type',
      [defaultId],
    );
    for (final r in txRows) {
      final aid = r['aid'] as int;
      final s = (r['s'] as num).toDouble();
      if (!balances.containsKey(aid)) continue;
      balances[aid] = balances[aid]! + (r['type'] == 'income' ? s : -s);
    }
    final trRows = await db.query('transfers');
    for (final r in trRows) {
      final from = r['from_account_id'] as int;
      final to = r['to_account_id'] as int;
      final amt = (r['amount'] as num).toDouble();
      if (balances.containsKey(from)) balances[from] = balances[from]! - amt;
      if (balances.containsKey(to)) balances[to] = balances[to]! + amt;
    }
    return balances;
  }

  Future<int> insertTransfer(TransferModel transfer) async {
    final db = await instance.database;
    return await db.insert('transfers', transfer.toMap());
  }

  Future<List<TransferModel>> getTransfers() async {
    final db = await instance.database;
    final rows = await db.query('transfers', orderBy: 'date DESC, id DESC');
    return rows.map((r) => TransferModel.fromMap(r)).toList();
  }

  Future<void> deleteTransfer(int id) async {
    final db = await instance.database;
    await db.delete('transfers', where: 'id = ?', whereArgs: [id]);
  }

  // --- Kategori buatan sendiri ---

  Future<List<CategoryModel>> getCustomCategories() async {
    final db = await instance.database;
    final rows = await db.query('categories', orderBy: 'id ASC');
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<void> saveCustomCategory(CategoryModel category) async {
    final db = await instance.database;
    await db.insert(
      'categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Menghapus kategori buatan. Bila masih dipakai transaksi atau jadwal berulang, kategori hanya
  /// diarsipkan supaya nama dan ikonnya tetap tampil. Mengembalikan true bila benar-benar terhapus.
  Future<bool> removeCustomCategory(String id) async {
    final db = await instance.database;
    return await db.transaction((txn) async {
      final used = Sqflite.firstIntValue(await txn.rawQuery(
            'SELECT (SELECT COUNT(*) FROM transactions WHERE category_id = ?) + '
            '(SELECT COUNT(*) FROM recurring WHERE category_id = ?)',
            [id, id],
          )) ??
          0;
      await txn.delete('category_budgets', where: 'category_id = ?', whereArgs: [id]);
      if (used > 0) {
        await txn.update('categories', {'archived': 1}, where: 'id = ?', whereArgs: [id]);
        return false;
      }
      await txn.delete('categories', where: 'id = ?', whereArgs: [id]);
      return true;
    });
  }

  // --- Budget per kategori ---

  Future<Map<String, double>> getCategoryBudgets() async {
    final db = await instance.database;
    final rows = await db.query('category_budgets');
    return {
      for (final r in rows) r['category_id'] as String: (r['amount'] as num).toDouble(),
    };
  }

  /// [amount] nol atau kurang menghapus batas kategori itu.
  Future<void> setCategoryBudget(String categoryId, double amount) async {
    final db = await instance.database;
    if (amount <= 0) {
      await db.delete('category_budgets', where: 'category_id = ?', whereArgs: [categoryId]);
      return;
    }
    await db.insert(
      'category_budgets',
      {'category_id': categoryId, 'amount': amount},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // --- Transaksi berulang ---

  Future<List<RecurringModel>> getRecurring() async {
    final db = await instance.database;
    final rows = await db.query('recurring', orderBy: 'next_date ASC, id ASC');
    return rows.map(RecurringModel.fromMap).toList();
  }

  Future<void> saveRecurring(RecurringModel item) async {
    final db = await instance.database;
    if (item.id == null) {
      await db.insert('recurring', item.toMap());
    } else {
      await db.update('recurring', item.toMap(), where: 'id = ?', whereArgs: [item.id]);
    }
  }

  Future<void> deleteRecurring(int id) async {
    final db = await instance.database;
    await db.delete('recurring', where: 'id = ?', whereArgs: [id]);
  }

  /// Mencatat semua transaksi berulang yang sudah jatuh tempo sampai hari ini, lalu memajukan
  /// jadwalnya. Pencatatan dan pemajuan jadwal berada dalam satu transaksi database, jadi tidak
  /// mungkin tercatat dua kali. Mengembalikan jumlah transaksi yang dibuat.
  Future<int> applyDueRecurring(DateTime now) async {
    final db = await instance.database;
    final defaultAccount = await getDefaultAccountId();
    return await db.transaction((txn) async {
      final accountRows = await txn.query('accounts', columns: ['id']);
      final accountIds = accountRows.map((r) => r['id'] as int).toSet();
      final rows = await txn.query('recurring', where: 'active = 1');
      var created = 0;
      for (final item in rows.map(RecurringModel.fromMap)) {
        final due = Recurrence.dueUntil(item, now);
        if (due.isEmpty) continue;
        final account = accountIds.contains(item.accountId) ? item.accountId! : defaultAccount;
        for (final day in due) {
          await txn.insert('transactions', {
            'title': item.title,
            'amount': item.amount,
            'type': item.type.name,
            'category_id': item.categoryId,
            'date': DateTime(day.year, day.month, day.day, 8).toIso8601String(),
            'note': item.title,
            'account_id': account,
          });
          created++;
        }
        await txn.update(
          'recurring',
          {
            'next_date': Recurrence.next(due.last, item.frequency, item.anchorDay)
                .toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [item.id],
        );
      }
      return created;
    });
  }

  // --- Savings Goals CRUD ---
  Future<int> insertSavingsGoal(SavingsGoalModel goal) async {
    final db = await instance.database;
    return await db.insert('savings_goals', goal.toMap());
  }

  Future<List<SavingsGoalModel>> getAllSavingsGoals() async {
    final db = await instance.database;
    final result = await db.query('savings_goals', orderBy: 'id ASC');
    return result.map((json) => SavingsGoalModel.fromMap(json)).toList();
  }

  Future<int> updateSavingsGoal(SavingsGoalModel goal) async {
    final db = await instance.database;
    return await db.update(
      'savings_goals',
      goal.toMap(),
      where: 'id = ?',
      whereArgs: [goal.id],
    );
  }

  Future<int> deleteSavingsGoal(int id) async {
    final db = await instance.database;
    return await db.delete('savings_goals', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> topUpSavingsGoal(int id, double additionalAmount) async {
    final db = await instance.database;
    final goals = await db.query('savings_goals', where: 'id = ?', whereArgs: [id]);
    if (goals.isEmpty) return 0;
    final current = (goals.first['current_amount'] as num).toDouble();
    final newAmount = current + additionalAmount;
    return await db.update(
      'savings_goals',
      {'current_amount': newAmount},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Top-up pot sekaligus mencatat pengeluaran bertipe "Savings" agar saldo
  /// di Home ikut berkurang. Keduanya dijalankan dalam satu transaksi database.
  /// [accountId] dompet asal uangnya; null = dompet utama.
  Future<void> topUpSavingsGoalAndRecord(int id, double amount, {int? accountId}) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      final goals = await txn.query('savings_goals', where: 'id = ?', whereArgs: [id]);
      if (goals.isEmpty) return;
      final current = (goals.first['current_amount'] as num).toDouble();
      final title = goals.first['title'] as String;
      await txn.update(
        'savings_goals',
        {'current_amount': current + amount},
        where: 'id = ?',
        whereArgs: [id],
      );
      final accRows = await txn.rawQuery('SELECT MIN(id) AS id FROM accounts');
      await txn.insert('transactions', {
        'account_id': accountId ?? accRows.first['id'],
        'title': 'Top-up: $title',
        'amount': amount,
        'type': 'expense',
        'category_id': 'cat_savings',
        'date': DateTime.now().toIso8601String(),
        'note': 'Top-up kantong tabungan',
      });
    });
  }

  Future<void> seedDefaultSavingsGoalsIfEmpty() async {
    final db = await instance.database;
    final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM savings_goals'));
    if (count == null || count == 0) {
      await db.insert('savings_goals', {
        'title': 'Emergency Fund',
        'target_amount': 5000.0,
        'current_amount': 4200.0,
        'emoji': '🛡️',
        'target_date': DateTime.now().add(const Duration(days: 90)).toIso8601String(),
      });
      await db.insert('savings_goals', {
        'title': 'Japan Trip',
        'target_amount': 3500.0,
        'current_amount': 2800.0,
        'emoji': '🌸',
        'target_date': DateTime.now().add(const Duration(days: 180)).toIso8601String(),
      });
      await db.insert('savings_goals', {
        'title': 'Desk Setup',
        'target_amount': 1200.0,
        'current_amount': 950.0,
        'emoji': '💻',
        'target_date': DateTime.now().add(const Duration(days: 60)).toIso8601String(),
      });
      await db.insert('savings_goals', {
        'title': 'Concert Tickets',
        'target_amount': 300.0,
        'current_amount': 300.0,
        'emoji': '🎟️',
        'target_date': DateTime.now().add(const Duration(days: 30)).toIso8601String(),
      });
    }
  }

  Future<int> getSavingsGoalsCount() async {
    final db = await instance.database;
    final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM savings_goals'));
    return count ?? 0;
  }

  // --- Settings & Preferences CRUD ---
  static bool _settingsTableVerified = false;

  Future<void> _ensureSettingsTable(Database db) async {
    if (_settingsTableVerified) return;
    await db.execute('''
      CREATE TABLE IF NOT EXISTS settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
    _settingsTableVerified = true;
  }

  Future<String?> getSetting(String key) async {
    try {
      final db = await instance.database;
      await _ensureSettingsTable(db);
      final res = await db.query('settings', where: 'key = ?', whereArgs: [key]);
      if (res.isNotEmpty) {
        return res.first['value'] as String?;
      }
      return null;
    } catch (e) {
      debugPrint('DbHelper getSetting error: $e');
      return null;
    }
  }

  Future<void> setSetting(String key, String value) async {
    try {
      final db = await instance.database;
      await _ensureSettingsTable(db);
      await db.insert(
        'settings',
        {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      debugPrint('DbHelper setSetting error: $e');
    }
  }

  /// Tanggal gajian (awal periode anggaran), 1..31. Default 25.
  Future<int> getSalaryDay() async {
    final v = int.tryParse(await getSetting('salary_day') ?? '');
    if (v == null || v < 1 || v > 31) return 25;
    return v;
  }

  /// Kurs 1 USD = X IDR yang dipakai saat konversi mata uang.
  Future<double> getUsdIdrRate() async {
    final v = double.tryParse(await getSetting('usd_idr_rate') ?? '');
    return (v != null && v > 0) ? v : 16000.0;
  }

  Future<void> setUsdIdrRate(double rate) async {
    await setSetting('usd_idr_rate', rate.toString());
  }

  /// Mengalikan seluruh nominal (transaksi, pot tabungan, anggaran bulanan)
  /// dengan [factor] lalu membulatkan ke [decimals] angka desimal.
  Future<void> convertAllAmounts(double factor, int decimals) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      await txn.rawUpdate(
        'UPDATE transactions SET amount = ROUND(amount * ?, ?)',
        [factor, decimals],
      );
      await txn.rawUpdate(
        'UPDATE savings_goals SET target_amount = ROUND(target_amount * ?, ?), '
        'current_amount = ROUND(current_amount * ?, ?)',
        [factor, decimals, factor, decimals],
      );
      await txn.rawUpdate(
        'UPDATE accounts SET opening_balance = ROUND(opening_balance * ?, ?)',
        [factor, decimals],
      );
      await txn.rawUpdate(
        'UPDATE transfers SET amount = ROUND(amount * ?, ?)',
        [factor, decimals],
      );
      await txn.rawUpdate(
        'UPDATE category_budgets SET amount = ROUND(amount * ?, ?)',
        [factor, decimals],
      );
      await txn.rawUpdate(
        'UPDATE recurring SET amount = ROUND(amount * ?, ?)',
        [factor, decimals],
      );
      final rows = await txn.query('settings', where: 'key = ?', whereArgs: ['monthly_budget']);
      if (rows.isNotEmpty) {
        final old = double.tryParse(rows.first['value'] as String);
        if (old != null) {
          final converted = double.parse((old * factor).toStringAsFixed(decimals));
          await txn.insert(
            'settings',
            {'key': 'monthly_budget', 'value': converted.toString()},
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  Future<double> getMonthlyBudget() async {
    final val = await getSetting('monthly_budget');
    if (val != null) {
      final parsed = double.tryParse(val);
      if (parsed != null && parsed > 0) return parsed;
    }
    final curr = await getSetting('currency') ?? 'IDR (Rp)';
    final isIdr = curr.contains('IDR') || curr.contains('Rp');
    return isIdr ? 5000000.0 : 1500.0;
  }

  Future<void> deleteSetting(String key) async {
    try {
      final db = await instance.database;
      await db.delete('settings', where: 'key = ?', whereArgs: [key]);
    } catch (e) {
      debugPrint('DbHelper deleteSetting error: $e');
    }
  }

  Future<void> setMonthlyBudget(double budget) async {
    await setSetting('monthly_budget', budget.toString());
  }

  Future<Map<String, String>> getUserProfile() async {
    final name = await getSetting('user_name') ?? '';
    final handle = await getSetting('user_handle') ?? '';
    final email = await getSetting('user_email') ?? '';
    final currency = await getSetting('currency') ?? 'IDR (Rp)';
    final salaryDay = await getSetting('salary_day') ?? '25';
    final budgetAlert = await getSetting('budget_alert_enabled') ?? 'true';
    final haptics = await getSetting('haptics_enabled') ?? 'true';

    return {
      'user_name': name,
      'user_handle': handle,
      'user_email': email,
      'currency': currency,
      'salary_day': salaryDay,
      'budget_alert_enabled': budgetAlert,
      'haptics_enabled': haptics,
    };
  }

  // --- Backup & Restore ---

  /// Seluruh isi tabel yang dibackup, siap di-encode ke JSON.
  Future<Map<String, List<Map<String, Object?>>>> exportAllTables() async {
    final db = await instance.database;
    await _ensureSettingsTable(db);
    final result = <String, List<Map<String, Object?>>>{};
    for (final table in _backupColumns.keys) {
      result[table] = await db.query(table);
    }
    result['settings'] = [
      for (final row in result['settings']!)
        if (!deviceOnlySettings.contains(row['key'])) row,
    ];
    result['receipts'] = [
      for (final row in result['receipts']!)
        {
          'transaction_id': row['transaction_id'],
          'image': base64Encode(row['image'] as List<int>),
        },
    ];
    return result;
  }

  /// Mengganti SEMUA data dengan [data] dari file backup. Berjalan dalam satu
  /// transaksi: bila ada baris yang gagal, seluruh perubahan dibatalkan.
  Future<void> importAllTables(Map<String, dynamic> data, int fromSchemaVersion) async {
    // Bila nanti schemaVersion naik, ubah format data backup lama
    // (fromSchemaVersion < schemaVersion) ke format baru di sini.
    final db = await instance.database;
    await _ensureSettingsTable(db);
    await db.transaction((txn) async {
      final deviceSettings = [
        for (final row in await txn.query('settings'))
          if (deviceOnlySettings.contains(row['key'])) Map<String, Object?>.of(row),
      ];
      for (final table in _backupColumns.keys) {
        await txn.delete(table);
      }
      for (final entry in _backupColumns.entries) {
        final rows = data[entry.key];
        if (rows is! List) continue;
        for (final raw in rows) {
          if (raw is! Map) {
            throw FormatException('Baris tidak valid di tabel ${entry.key}');
          }
          final row = <String, Object?>{};
          for (final column in entry.value) {
            if (raw.containsKey(column)) row[column] = raw[column];
          }
          if (entry.key == 'settings' && deviceOnlySettings.contains(row['key'])) continue;
          if (entry.key == 'receipts') row['image'] = base64Decode(row['image'] as String);
          await txn.insert(entry.key, row);
        }
      }
      for (final row in deviceSettings) {
        await txn.insert('settings', row, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      // Backup lama (v1) belum punya dompet: pastikan selalu ada dompet utama
      // dan setiap transaksi menunjuk ke dompet yang valid.
      final count = Sqflite.firstIntValue(
        await txn.rawQuery('SELECT COUNT(*) FROM accounts'),
      );
      if (count == null || count == 0) {
        await txn.insert('accounts', _defaultAccountMap());
      }
      await txn.rawUpdate(
        'UPDATE transactions SET account_id = (SELECT MIN(id) FROM accounts) '
        'WHERE account_id IS NULL OR account_id NOT IN (SELECT id FROM accounts)',
      );
    });
  }

  Future<void> resetAllData() async {
    final db = await instance.database;
    await db.delete('transactions');
    await db.delete('transfers');
    await db.delete('accounts');
    await db.insert('accounts', _defaultAccountMap());
    await db.delete('savings_goals');
    await db.delete('categories');
    await db.delete('category_budgets');
    await db.delete('recurring');
    await db.delete('receipts');
    await db.delete('settings');
    _settingsTableVerified = false;
    await _ensureSettingsTable(db);
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}
