import 'package:flutter_test/flutter_test.dart';
import 'package:luma/features/accounts/data/models/account.dart';
import 'package:luma/features/accounts/presentation/view_models/stale_accounts.dart';

void main() {
  final now = DateTime(2026, 12, 27, 8);

  Account account(String id, DateTime updatedAt, {bool isActive = true}) =>
      Account(
        id: id,
        name: id,
        balance: 0,
        isActive: isActive,
        balanceUpdatedAt: updatedAt,
      );

  test('counts calendar days from the fifth one on', () {
    final days = staleAccountDays(
      [
        account('four', DateTime(2026, 12, 23, 1)),
        account('five', DateTime(2026, 12, 22, 23)),
        account('old', DateTime(2026, 11, 27)),
      ],
      now: now,
    );

    expect(days, {'five': 5, 'old': 30});
  });

  test('ignores inactive accounts', () {
    final days = staleAccountDays(
      [account('closed', DateTime(2026, 1, 1), isActive: false)],
      now: now,
    );

    expect(days, isEmpty);
  });
}
