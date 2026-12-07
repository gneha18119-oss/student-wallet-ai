import 'package:flutter_test/flutter_test.dart';
import 'package:student_wallet_ai/models/wallet_entry.dart';

void main() {
  test('wallet entry serializes and restores', () {
    final original = WalletEntry(
      id: '1',
      title: 'Lunch',
      amount: 120,
      category: 'Food',
      type: 'Expense',
      date: DateTime(2026, 12, 1),
      payment: 'UPI',
    );

    final restored = WalletEntry.fromJson(
      original.toJson(),
    );

    expect(restored.title, 'Lunch');
    expect(restored.amount, 120);
    expect(restored.type, 'Expense');
  });
}
