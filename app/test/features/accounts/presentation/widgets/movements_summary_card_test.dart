import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma/core/utils/currency_format.dart';
import 'package:luma/features/accounts/presentation/widgets/movements_summary_card.dart';

void main() {
  Widget host({required double? remainder, bool uncontrolledEnabled = true}) {
    return MaterialApp(
      home: Scaffold(
        body: MovementsSummaryCard(
          total: -601.62,
          remainder: remainder,
          currency: 'EUR',
          uncontrolledExpensesEnabled: uncontrolledEnabled,
        ),
      ),
    );
  }

  testWidgets('says that saving adjusts the balance when it is allowed',
      (tester) async {
    await tester.pumpWidget(host(remainder: -0.80));

    expect(find.text('Diferencia sin justificar'), findsOneWidget);
    expect(find.text(formatCurrency(-0.80, 'EUR')), findsOneWidget);
    expect(
      find.text(
        'Puedes guardar. Se ajustará el saldo como gasto no controlado, '
        'sin registrar un movimiento.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('asks for expenses when saving is blocked', (tester) async {
    await tester.pumpWidget(
      host(remainder: -0.80, uncontrolledEnabled: false),
    );

    expect(find.text('Falta justificar'), findsOneWidget);
    expect(find.text(formatCurrency(-0.80, 'EUR')), findsOneWidget);
    expect(
      find.text(
        'Para guardar, hay que cubrir este importe con gastos. '
        'Los gastos no controlados están desactivados.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('asks for incomes when an income is missing', (tester) async {
    await tester.pumpWidget(host(remainder: 5, uncontrolledEnabled: false));

    expect(find.text('+${formatCurrency(5, 'EUR')}'), findsOneWidget);
    expect(
      find.text(
        'Para guardar, hay que cubrir este importe con ingresos. '
        'Los gastos no controlados están desactivados.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('does not block a fully covered difference', (tester) async {
    await tester.pumpWidget(
      host(remainder: 0.001, uncontrolledEnabled: false),
    );

    expect(find.text('Coincide con la diferencia'), findsOneWidget);
    expect(find.text('Falta justificar'), findsNothing);
  });

  testWidgets('asks for the new balance before computing', (tester) async {
    await tester.pumpWidget(host(remainder: null));

    expect(find.text('Falta el saldo nuevo'), findsOneWidget);
    expect(find.text('Diferencia sin justificar'), findsNothing);
  });
}
