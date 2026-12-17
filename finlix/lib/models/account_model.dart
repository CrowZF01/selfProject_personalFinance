/// Satu dompet (mis. Tunai, Bank, E-Wallet).
class AccountModel {
  final int? id;
  final String name;
  final String emoji;

  /// Saldo awal dompet sebelum transaksi pertama yang tercatat di aplikasi.
  final double openingBalance;

  const AccountModel({
    this.id,
    required this.name,
    this.emoji = '👛',
    this.openingBalance = 0,
  });

  AccountModel copyWith({
    int? id,
    String? name,
    String? emoji,
    double? openingBalance,
  }) {
    return AccountModel(
      id: id ?? this.id,
      name: name ?? this.name,
      emoji: emoji ?? this.emoji,
      openingBalance: openingBalance ?? this.openingBalance,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'emoji': emoji,
        'opening_balance': openingBalance,
      };

  factory AccountModel.fromMap(Map<String, dynamic> map) {
    return AccountModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      emoji: (map['emoji'] as String?) ?? '👛',
      openingBalance: (map['opening_balance'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Pemindahan uang antar dompet. Bukan pemasukan/pengeluaran, jadi tidak
/// ikut statistik maupun anggaran; hanya menggeser saldo antar dompet.
class TransferModel {
  final int? id;
  final int fromAccountId;
  final int toAccountId;
  final double amount;
  final DateTime date;
  final String? note;

  const TransferModel({
    this.id,
    required this.fromAccountId,
    required this.toAccountId,
    required this.amount,
    required this.date,
    this.note,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'from_account_id': fromAccountId,
        'to_account_id': toAccountId,
        'amount': amount,
        'date': date.toIso8601String(),
        'note': note,
      };

  factory TransferModel.fromMap(Map<String, dynamic> map) {
    return TransferModel(
      id: map['id'] as int?,
      fromAccountId: map['from_account_id'] as int,
      toAccountId: map['to_account_id'] as int,
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
      note: map['note'] as String?,
    );
  }
}
