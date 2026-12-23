import 'dart:convert';
import 'dart:io' show File;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' show join;
import 'package:sqflite/sqflite.dart' show getDatabasesPath;

import '../data/default_categories.dart';
import '../database/db_helper.dart';
import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../../models/transaction_model.dart';
import 'notification_service.dart';
import 'shiba_prefs.dart';
import 'ui_prefs.dart';

/// Kesalahan backup/restore dengan pesan yang siap ditampilkan ke pengguna.
class BackupException implements Exception {
  final String message;
  BackupException(this.message);

  @override
  String toString() => message;
}

/// Hasil membaca file backup, ditampilkan dulu ke pengguna sebelum dipulihkan.
class BackupPreview {
  final int schemaVersion;
  final DateTime? exportedAt;
  final Map<String, dynamic> data;

  BackupPreview({
    required this.schemaVersion,
    required this.exportedAt,
    required this.data,
  });

  int get transactionCount => (data['transactions'] as List?)?.length ?? 0;
  int get goalCount => (data['savings_goals'] as List?)?.length ?? 0;
}

/// Simpan / pulihkan backup JSON dan ekspor CSV transaksi.
///
/// Format file backup:
/// {
///   "app": "finlix",
///   "format_version": 1,
///   "schema_version": 1,              // = DbHelper.schemaVersion
///   "exported_at": "2026-12-13T07:30:00.000",
///   "data": { "transactions": [...], "savings_goals": [...], "settings": [...] }
/// }
class BackupService {
  BackupService._();
  static final BackupService instance = BackupService._();

  static const String appId = 'finlix';
  static const int formatVersion = 1;
  static const String _safetyFileName = 'finlix_pre_restore.json';

  // ---------------------------------------------------------------------------
  // Backup JSON
  // ---------------------------------------------------------------------------

  Future<Uint8List> buildBackupBytes() async {
    final data = await DbHelper.instance.exportAllTables();
    final payload = {
      'app': appId,
      'format_version': formatVersion,
      'schema_version': DbHelper.schemaVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'data': data,
    };
    final json = const JsonEncoder.withIndent('  ').convert(payload);
    return Uint8List.fromList(utf8.encode(json));
  }

  /// Membuka dialog simpan file. `true` bila tersimpan, `false` bila dibatalkan.
  Future<bool> saveBackupFile() async {
    final bytes = await buildBackupBytes();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final uri = await FilePicker.saveFile(
      fileName: 'finlix_backup_$stamp.json',
      bytes: bytes,
      mimeType: 'application/json',
      dialogTitle: 'Simpan Backup FinLix',
    );
    if (uri == null) return false;
    await DbHelper.instance.setSetting(
      'last_backup_at',
      DateTime.now().toIso8601String(),
    );
    await NotificationService.instance.refreshUnreadCount();
    return true;
  }

  // ---------------------------------------------------------------------------
  // Restore
  // ---------------------------------------------------------------------------

  /// Memilih file backup lalu membacanya. `null` bila pengguna membatalkan.
  Future<BackupPreview?> pickBackupFile() async {
    final file = await FilePicker.pickFile(
      type: FileType.any,
      dialogTitle: 'Pilih file backup FinLix (.json)',
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return parseBackup(bytes);
  }

  /// Memvalidasi isi file backup. Melempar [BackupException] bila tidak valid.
  BackupPreview parseBackup(Uint8List bytes) {
    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(bytes));
    } catch (_) {
      throw BackupException(
        'File tidak bisa dibaca. Pastikan memilih file backup FinLix (.json).',
      );
    }

    if (decoded is! Map || decoded['app'] != appId || decoded['data'] is! Map) {
      throw BackupException('File ini bukan backup FinLix.');
    }

    final schema = decoded['schema_version'];
    if (schema is! int || schema < 1) {
      throw BackupException('Versi file backup tidak dikenali.');
    }
    if (schema > DbHelper.schemaVersion) {
      throw BackupException(
        'Backup ini dibuat oleh versi FinLix yang lebih baru. Perbarui aplikasi dulu.',
      );
    }

    final data = Map<String, dynamic>.from(decoded['data'] as Map);
    for (final table in DbHelper.backupTables) {
      final rows = data[table];
      if (rows != null && rows is! List) {
        throw BackupException('Isi backup rusak (tabel "$table" tidak valid).');
      }
    }

    return BackupPreview(
      schemaVersion: schema,
      exportedAt: DateTime.tryParse(decoded['exported_at']?.toString() ?? ''),
      data: data,
    );
  }

  /// Mengganti SEMUA data dengan isi backup. Data saat ini disimpan dulu
  /// sebagai salinan pengaman agar pemulihan bisa dibatalkan.
  Future<void> restore(BackupPreview preview) async {
    await _saveSafetyCopy();
    try {
      await DbHelper.instance.importAllTables(preview.data, preview.schemaVersion);
    } catch (e) {
      // Import berjalan di dalam satu transaksi database: bila gagal, data lama tetap utuh.
      throw BackupException('Gagal memulihkan, data tidak diubah. Detail: $e');
    }
    await _reloadAppState();
  }

  Future<bool> hasSafetyCopy() async {
    if (kIsWeb) return false;
    try {
      return await File(await _safetyPath()).exists();
    } catch (_) {
      return false;
    }
  }

  /// Mengembalikan data ke kondisi sebelum pemulihan terakhir.
  Future<void> undoLastRestore() async {
    if (kIsWeb) {
      throw BackupException('Fitur ini tidak tersedia di versi web.');
    }
    final file = File(await _safetyPath());
    if (!await file.exists()) {
      throw BackupException('Tidak ada data sebelum pemulihan yang tersimpan.');
    }
    final preview = parseBackup(await file.readAsBytes());
    try {
      await DbHelper.instance.importAllTables(preview.data, preview.schemaVersion);
    } catch (e) {
      throw BackupException('Gagal membatalkan pemulihan, data tidak diubah. Detail: $e');
    }
    await file.delete();
    await _reloadAppState();
  }

  /// Menghapus salinan pengaman; dipakai saat pengguna menghapus semua data.
  Future<void> deleteSafetyCopy() async {
    if (kIsWeb) return;
    try {
      final file = File(await _safetyPath());
      if (await file.exists()) await file.delete();
    } catch (e) {
      debugPrint('BackupService.deleteSafetyCopy: $e');
    }
  }

  Future<String> _safetyPath() async {
    final dir = await getDatabasesPath();
    return join(dir, _safetyFileName);
  }

  Future<void> _saveSafetyCopy() async {
    if (kIsWeb) return;
    final bytes = await buildBackupBytes();
    await File(await _safetyPath()).writeAsBytes(bytes, flush: true);
  }

  /// Memuat ulang preferensi global (mata uang, tema, bahasa, notifikasi) setelah data diganti.
  Future<void> _reloadAppState() async {
    await AppFormatters.init();
    await AppTheme.init();
    await AppStrings.init();
    DefaultCategories.setCustom(await DbHelper.instance.getCustomCategories());
    await ShibaPrefs.load();
    await UiPrefs.load();
    await NotificationService.instance.refreshUnreadCount();
  }

  // ---------------------------------------------------------------------------
  // Ekspor CSV
  // ---------------------------------------------------------------------------

  /// Membuat isi CSV transaksi (pemisah titik koma agar langsung terbaca Excel
  /// berbahasa Indonesia; diawali BOM UTF-8).
  String buildTransactionsCsv(
    List<TransactionModel> transactions, {
    Map<int, String> accountNames = const {},
  }) {
    String q(String v) => '"${v.replaceAll('"', '""')}"';
    final buffer = StringBuffer('﻿');
    buffer.write('Tanggal;Jam;Tipe;Dompet;Kategori;Judul;Catatan;Nominal\r\n');
    for (final tx in transactions) {
      final cat = AppStrings.category(tx.categoryId);
      final amount = AppFormatters.isIdr
          ? tx.amount.round().toString()
          : tx.amount.toStringAsFixed(2);
      buffer.write([
        DateFormat('yyyy-MM-dd').format(tx.date),
        DateFormat('HH:mm').format(tx.date),
        tx.type == TransactionType.income ? 'Pemasukan' : 'Pengeluaran',
        q(accountNames[tx.accountId] ?? ''),
        q(cat),
        q(tx.title),
        q(tx.note ?? ''),
        amount,
      ].join(';'));
      buffer.write('\r\n');
    }
    return buffer.toString();
  }

  /// Membuka dialog simpan file CSV. `true` bila tersimpan.
  Future<bool> saveTransactionsCsv() async {
    final txs = await DbHelper.instance.getAllTransactions();
    final accounts = await DbHelper.instance.getAccounts();
    final csv = buildTransactionsCsv(
      txs,
      accountNames: {for (final a in accounts) a.id!: a.name},
    );
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final uri = await FilePicker.saveFile(
      fileName: 'finlix_transaksi_$stamp.csv',
      bytes: Uint8List.fromList(utf8.encode(csv)),
      mimeType: 'text/csv',
      dialogTitle: 'Simpan Transaksi (CSV)',
    );
    return uri != null;
  }
}
