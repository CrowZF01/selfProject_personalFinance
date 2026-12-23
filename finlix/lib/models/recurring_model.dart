import 'transaction_model.dart';

enum RecurringFrequency { daily, weekly, monthly, yearly }

/// Transaksi yang dicatat otomatis setiap [frequency].
class RecurringModel {
  final int? id;
  final String title;
  final double amount;
  final TransactionType type;
  final String categoryId;
  final int? accountId;
  final RecurringFrequency frequency;

  /// Tanggal jatuh tempo berikutnya (tanpa jam).
  final DateTime nextDate;

  /// Tanggal asli dalam bulan (1..31). Disimpan terpisah supaya tagihan tanggal 31 kembali ke
  /// tanggal 31 setelah melewati bulan yang lebih pendek.
  final int anchorDay;
  final bool active;

  const RecurringModel({
    this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.categoryId,
    this.accountId,
    required this.frequency,
    required this.nextDate,
    required this.anchorDay,
    this.active = true,
  });

  RecurringModel copyWith({
    int? id,
    String? title,
    double? amount,
    TransactionType? type,
    String? categoryId,
    int? accountId,
    RecurringFrequency? frequency,
    DateTime? nextDate,
    int? anchorDay,
    bool? active,
  }) {
    return RecurringModel(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      accountId: accountId ?? this.accountId,
      frequency: frequency ?? this.frequency,
      nextDate: nextDate ?? this.nextDate,
      anchorDay: anchorDay ?? this.anchorDay,
      active: active ?? this.active,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'amount': amount,
        'type': type.name,
        'category_id': categoryId,
        'account_id': accountId,
        'frequency': frequency.name,
        'next_date': nextDate.toIso8601String(),
        'anchor_day': anchorDay,
        'active': active ? 1 : 0,
      };

  factory RecurringModel.fromMap(Map<String, Object?> map) => RecurringModel(
        id: map['id'] as int?,
        title: map['title'] as String,
        amount: (map['amount'] as num).toDouble(),
        type: map['type'] == 'income' ? TransactionType.income : TransactionType.expense,
        categoryId: map['category_id'] as String,
        accountId: map['account_id'] as int?,
        frequency: RecurringFrequency.values.firstWhere(
          (f) => f.name == map['frequency'],
          orElse: () => RecurringFrequency.monthly,
        ),
        nextDate: DateTime.parse(map['next_date'] as String),
        anchorDay: (map['anchor_day'] as num).toInt(),
        active: map['active'] != 0,
      );
}
