import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma/core/utils/currency_format.dart';
import 'package:luma/features/accounts/presentation/widgets/opening_summary_card.dart';

void main() {
  Widget host({required double remainder, bool uncontrolledEnabled = true}) {
    return MaterialApp(
      home: Scaffold(
        body: OpeningSummaryCard(
          previousBalance: 100,
          openingBalance: 80,
          difference: -20,
          movementsTotal: -15,
          remainder: remainder,
          currency: 'EUR',
          openingMonthLabel: 'diciembre',
          previousMonthLabel: 'noviembre',
          uncontrolledExpensesEnabled: uncontrolledEnabled,
        ),
      ),
    );
  }

  testWidgets('says where a pending amount goes when saving is allowed',
      (tester) async {
    await tester.pumpWidget(host(remainder: -5));

    expect(find.text('Diferencia sin justificar'), findsOneWidget);
    expect(find.text(formatCurrency(-5, 'EUR')), findsOneWidget);
    expect(
      find.text(
        'Puedes guardar. Se sumará como gasto no controlado de noviembre, '
        'sin registrar un movimiento.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('asks for movements when saving is blocked', (tester) async {
    await tester.pumpWidget(host(remainder: 5, uncontrolledEnabled: false));

    expect(find.text('Falta justificar'), findsOneWidget);
    expect(
      find.text(
        'Para guardar, hay que cubrir este importe con ingresos. '
        'Los gastos no controlados están desactivados.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('does not block a fully covered difference', (tester) async {
    await tester.pumpWidget(host(remainder: 0, uncontrolledEnabled: false));

    expect(find.text('Coincide con la diferencia'), findsOneWidget);
    expect(find.text('Falta justificar'), findsNothing);
  });
}
