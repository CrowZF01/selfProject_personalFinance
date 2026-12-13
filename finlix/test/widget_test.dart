import 'package:flutter_test/flutter_test.dart';
import 'package:finlix/core/utils/formatters.dart';
import 'package:finlix/models/savings_goal_model.dart';
import 'package:finlix/models/transaction_model.dart';

void main() {
  test('TransactionModel toMap/fromMap round trip', () {
    final tx = TransactionModel(
      id: 1,
      title: 'Kopi',
      amount: 25000,
      type: TransactionType.expense,
      categoryId: 'cat_coffee',
      date: DateTime(2026, 12, 9, 10, 30),
      note: 'Kopi',
    );
    final back = TransactionModel.fromMap(tx.toMap());
    expect(back.id, 1);
    expect(back.title, 'Kopi');
    expect(back.amount, 25000);
    expect(back.type, TransactionType.expense);
    expect(back.date, DateTime(2026, 12, 9, 10, 30));
  });

  test('SavingsGoalModel progress calculation', () {
    final goal = SavingsGoalModel(
      title: 'Laptop',
      targetAmount: 1000,
      currentAmount: 250,
      emoji: '💻',
    );
    expect(goal.progressPercent, 25.0);
    expect(goal.remainingAmount, 750);
    expect(goal.isCompleted, false);
  });

  test('IDR currency formatting', () {
    AppFormatters.currencyNotifier.value = 'IDR (Rp)';
    expect(AppFormatters.formatCurrency(150000), 'Rp 150.000');
  });
}
