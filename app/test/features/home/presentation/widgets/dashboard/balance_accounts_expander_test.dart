import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma/features/accounts/data/models/account.dart';
import 'package:luma/features/home/presentation/widgets/dashboard/balance_accounts_expander.dart';

void main() {
  Account account(String id, String name) => Account(
        id: id,
        name: name,
        balance: 100,
        isActive: true,
        balanceUpdatedAt: DateTime(2026, 10, 1),
      );

  final accounts = [account('a1', 'Cuenta 1'), account('a2', 'Cuenta Extra')];

  final opened = <String>[];
  final completed = <String>[];

  setUp(() {
    opened.clear();
    completed.clear();
  });

  Future<void> pumpExpanded(
    WidgetTester tester, {
    Set<String> pending = const {},
    Map<String, int> staleDays = const {},
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: BalanceAccountsExpander(
              accounts: accounts,
              currency: 'USD',
              onOpenAccount: opened.add,
              pendingAccountIds: pending,
              staleDaysByAccountId: staleDays,
              onCompletePendingBalance: completed.add,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ver cuentas'));
    await tester.pumpAndSettle();
  }

  testWidgets('has no settings button next to the title', (tester) async {
    await pumpExpanded(tester);

    expect(find.text('Saldo por cuenta'), findsOneWidget);
    expect(find.byIcon(Icons.settings), findsNothing);
    expect(find.byIcon(Icons.settings_outlined), findsNothing);
  });

  testWidgets('shows a chevron on every account', (tester) async {
    await pumpExpanded(tester);

    expect(find.byIcon(Icons.chevron_right_rounded), findsNWidgets(2));
  });

  testWidgets('opens the account that is tapped', (tester) async {
    await pumpExpanded(tester);

    await tester.tap(find.text('Cuenta Extra'));
    await tester.pump();

    expect(opened, ['a2']);
    expect(completed, isEmpty);
  });

  testWidgets('the chevron opens the account too', (tester) async {
    await pumpExpanded(tester);

    await tester.tap(find.byIcon(Icons.chevron_right_rounded).first);
    await tester.pump();

    expect(opened, ['a1']);
  });

  testWidgets('tells under the name how long an account is outdated',
      (tester) async {
    await pumpExpanded(tester, staleDays: {'a1': 6});

    final note = find.text('Sin actualizar hace 6 días');
    expect(note, findsOneWidget);
    expect(
      tester.getTopLeft(note).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.text('Cuenta 1')).dy),
    );
  });

  group('with a missing opening balance', () {
    const warningIcon = Icons.warning_amber_rounded;

    testWidgets('shows only the warning icon, without the text',
        (tester) async {
      await pumpExpanded(tester, pending: {'a1'});

      expect(find.byIcon(warningIcon), findsOneWidget);
      expect(find.text('Falta cargar el saldo inicial'), findsNothing);
    });

    testWidgets('the warning icon completes the balance and nothing else',
        (tester) async {
      await pumpExpanded(tester, pending: {'a1'});

      await tester.tap(find.byIcon(warningIcon));
      await tester.pump();

      expect(completed, ['a1']);
      expect(opened, isEmpty);
    });

    testWidgets('the rest of the row still opens the account',
        (tester) async {
      await pumpExpanded(tester, pending: {'a1'});

      await tester.tap(find.text('Cuenta 1'));
      await tester.pump();

      expect(opened, ['a1']);
      expect(completed, isEmpty);
    });

    testWidgets('keeps a single chevron per row', (tester) async {
      await pumpExpanded(tester, pending: {'a1'});

      expect(find.byIcon(Icons.chevron_right_rounded), findsNWidgets(2));
    });

    testWidgets('places the warning between the name and the balance',
        (tester) async {
      await pumpExpanded(tester, pending: {'a1'});

      final name = tester.getTopLeft(find.text('Cuenta 1')).dx;
      final warning = tester.getTopLeft(find.byIcon(warningIcon)).dx;
      final balance = tester.getTopLeft(find.textContaining('100').first).dx;

      expect(name, lessThan(warning));
      expect(warning, lessThan(balance));
    });
  });

  group('row layout by screen width', () {
    void setWidth(WidgetTester tester, double width) {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    testWidgets('keeps the balance next to the name on regular screens',
        (tester) async {
      setWidth(tester, 420);
      await pumpExpanded(tester);

      final name = tester.getRect(find.text('Cuenta 1'));
      final balance = tester.getRect(find.textContaining('100').first);

      expect(balance.left, greaterThan(name.right));
      expect(balance.top, lessThan(name.bottom));
    });

    testWidgets('puts the balance under the name on very narrow screens',
        (tester) async {
      setWidth(tester, 260);
      await pumpExpanded(tester, pending: {'a1'});

      final name = tester.getRect(find.text('Cuenta 1'));
      final balance = tester.getRect(find.textContaining('100').first);

      expect(balance.top, greaterThanOrEqualTo(name.bottom));
      expect(balance.left, closeTo(name.left, 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('keeps the warning and its action on very narrow screens',
        (tester) async {
      setWidth(tester, 260);
      await pumpExpanded(tester, pending: {'a1'});

      await tester.tap(find.byIcon(Icons.warning_amber_rounded));
      await tester.pump();

      expect(completed, ['a1']);
      expect(opened, isEmpty);
    });
  });
}
