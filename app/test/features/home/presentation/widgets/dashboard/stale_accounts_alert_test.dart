import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma/features/home/presentation/widgets/dashboard/stale_accounts_alert.dart';

void main() {
  Widget host(Map<String, int> daysByName) => MaterialApp(
        home: Scaffold(body: StaleAccountsAlert(daysByName: daysByName)),
      );

  testWidgets('names the account when only one is outdated', (tester) async {
    await tester.pumpWidget(host({'Ahorros': 6}));

    expect(find.text('Ahorros lleva 6 días sin actualizarse'), findsOneWidget);
  });

  testWidgets('counts the accounts when several are outdated',
      (tester) async {
    await tester.pumpWidget(host({'Ahorros': 6, 'Sueldo': 9}));

    expect(
      find.text('2 cuentas llevan 5 días o más sin actualizarse'),
      findsOneWidget,
    );
  });
}
