import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma/core/utils/currency_format.dart';
import 'package:luma/features/accounts/presentation/widgets/remainder_hint.dart';

void main() {
  Widget host({required double remainder, bool uncontrolledEnabled = true}) {
    return MaterialApp(
      home: Scaffold(
        body: RemainderHint(
          remainder: remainder,
          currency: 'EUR',
          uncontrolledExpensesEnabled: uncontrolledEnabled,
        ),
      ),
    );
  }

  const disabledNote = 'Los gastos no controlados están desactivados. '
      'Cargá movimientos hasta llegar a cero.';

  testWidgets('shows the pending amount with its sign', (tester) async {
    await tester.pumpWidget(host(remainder: 25));

    expect(
      find.text('Todavía falta justificar +${formatCurrency(25, 'EUR')}.'),
      findsOneWidget,
    );
    expect(find.text(disabledNote), findsNothing);
  });

  testWidgets('keeps the amount when uncontrolled expenses are disabled',
      (tester) async {
    await tester.pumpWidget(
      host(remainder: -25, uncontrolledEnabled: false),
    );

    expect(
      find.text('Todavía falta justificar ${formatCurrency(-25, 'EUR')}.'),
      findsOneWidget,
    );
    expect(find.text(disabledNote), findsOneWidget);
  });

  testWidgets('treats a rounding leftover as fully justified', (tester) async {
    await tester.pumpWidget(
      host(remainder: 0.001, uncontrolledEnabled: false),
    );

    expect(find.text('Ya justificaste toda la diferencia.'), findsOneWidget);
    expect(find.text(disabledNote), findsNothing);
  });
}
