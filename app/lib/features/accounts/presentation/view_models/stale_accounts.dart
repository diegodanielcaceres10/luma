import '../../data/models/account.dart';

/// Days without a balance update from which an account counts as outdated.
/// Keep in sync with the `notifications_due` database function.
const kStaleAccountDays = 5;

/// Calendar days since the last balance update of each outdated active
/// account, keyed by account id.
Map<String, int> staleAccountDays(
  Iterable<Account> accounts, {
  required DateTime now,
}) {
  // UTC dates, so a daylight saving change can't shorten a day.
  DateTime dayOf(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);

  final today = dayOf(now);
  return {
    for (final account in accounts)
      if (account.isActive &&
          today.difference(dayOf(account.balanceUpdatedAt)).inDays >=
              kStaleAccountDays)
        account.id: today.difference(dayOf(account.balanceUpdatedAt)).inDays,
  };
}
