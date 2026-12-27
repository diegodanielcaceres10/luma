import 'package:flutter/material.dart';

import '../../../../accounts/presentation/view_models/stale_accounts.dart';

const kStaleAccountColor = Color(0xFFFBBF24);

/// Dashboard notice for the accounts whose balance is outdated.
class StaleAccountsAlert extends StatelessWidget {
  /// Days without an update, keyed by account name. Must not be empty.
  final Map<String, int> daysByName;

  const StaleAccountsAlert({super.key, required this.daysByName});

  @override
  Widget build(BuildContext context) {
    final label = daysByName.length == 1
        ? '${daysByName.keys.first} lleva ${daysByName.values.first} días '
            'sin actualizarse'
        : '${daysByName.length} cuentas llevan $kStaleAccountDays días o más '
            'sin actualizarse';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: kStaleAccountColor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: kStaleAccountColor.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.history_rounded,
            color: kStaleAccountColor,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFFFDE68A),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
