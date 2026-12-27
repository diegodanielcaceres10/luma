import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma/core/utils/currency_format.dart';
import 'package:luma/features/accounts/presentation/widgets/justify_cards.dart';

void main() {
  Widget host({required double total, required double? remainder}) {
    return MaterialApp(
      home: Scaffold(
        body: JustifySummaryCard(
          total: total,
          remainder: remainder,
          currency: 'EUR',
        ),
      ),
    );
  }

  testWidgets('stacks the unjustified amount below the movements total',
      (tester) async {
    await tester.pumpWidget(host(total: -601.62, remainder: -0.80));

    final total = find.text(formatCurrency(-601.62, 'EUR'));
    final remainder = find.text(formatCurrency(-0.80, 'EUR'));

    expect(
      tester.getTopLeft(remainder).dy,
      greaterThan(tester.getBottomLeft(total).dy),
    );
    expect(
      tester.widget<Text>(remainder).style!.fontSize,
      greaterThan(tester.widget<Text>(total).style!.fontSize!),
    );
  });

  testWidgets('says that saving is allowed with a pending expense',
      (tester) async {
    await tester.pumpWidget(host(total: -10, remainder: -5));

    expect(find.text('Diferencia sin justificar'), findsOneWidget);
    expect(
      find.text(
        'Puedes guardar. Seguirá como gasto sin declarar de este mes.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('signs a pending income and names it', (tester) async {
    await tester.pumpWidget(host(total: 10, remainder: 5));

    expect(find.text('+${formatCurrency(5, 'EUR')}'), findsOneWidget);
    expect(
      find.text(
        'Puedes guardar. Seguirá como ingreso sin declarar de este mes.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows no pending amount once everything is justified',
      (tester) async {
    await tester.pumpWidget(host(total: -10, remainder: 0.001));

    expect(find.text('Todo justificado'), findsOneWidget);
    expect(find.text(formatCurrency(0.001, 'EUR')), findsNothing);
  });

  testWidgets('waits for the amount while it is loading', (tester) async {
    await tester.pumpWidget(host(total: 0, remainder: null));

    expect(find.text('Cargando datos'), findsOneWidget);
    expect(find.text('Diferencia sin justificar'), findsNothing);
  });
}
