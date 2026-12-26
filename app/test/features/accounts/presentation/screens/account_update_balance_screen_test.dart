import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma/features/accounts/data/models/account.dart';
import 'package:luma/features/accounts/presentation/screens/account_update_balance_screen.dart';
import 'package:luma/features/accounts/presentation/view_models/account_view_model.dart';
import 'package:luma/features/auth/presentation/view_models/preferences_view_model.dart';
import 'package:luma/features/categories/data/repositories/category_repository.dart';
import 'package:luma/features/categories/presentation/view_models/category_view_model.dart';
import 'package:luma/features/invoices/presentation/view_models/invoice_view_model.dart';
import 'package:luma/features/services/data/repositories/service_repository.dart';
import 'package:luma/features/services/presentation/view_models/service_view_model.dart';
import 'package:luma/features/transactions/presentation/view_models/transaction_view_model.dart';

import '../../../../helpers/fakes.dart';

class _UnusedCategoryRepository implements CategoryRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _UnusedServiceRepository implements ServiceRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

const _label = 'No hubo movimientos desde la última actualización';

void main() {
  late FakeAccountRepository repository;
  late AccountViewModel accountViewModel;
  late int doneCalls;

  setUp(() {
    repository = FakeAccountRepository();
    accountViewModel = AccountViewModel(
      repository,
      PreferencesViewModel(FakePreferencesRepository()),
    );
    doneCalls = 0;
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    // Tall enough for the lazy list to build the navigation buttons.
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final transactionViewModel = TransactionViewModel(
      FakeTransactionRepository(),
      FakeMonthlyBalanceRepository(),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AccountUpdateBalanceScreen(
            account: Account(
              id: 'a',
              name: 'Banco',
              balance: 100,
              isActive: true,
              balanceUpdatedAt: DateTime(2026, 12, 1),
            ),
            accountViewModel: accountViewModel,
            categoryViewModel: CategoryViewModel(_UnusedCategoryRepository()),
            serviceViewModel: ServiceViewModel(_UnusedServiceRepository()),
            invoiceViewModel: InvoiceViewModel(
              FakeInvoiceRepository(),
              transactionViewModel,
            ),
            transactionViewModel: transactionViewModel,
            userId: 'user',
            onDone: () => doneCalls++,
          ),
        ),
      ),
    );
  }

  Future<void> tapAndAnswer(WidgetTester tester, String answer) async {
    await tester.tap(find.text(_label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(answer));
    await tester.pumpAndSettle();
  }

  testWidgets('dates the balance without changing it once confirmed',
      (tester) async {
    await pumpScreen(tester);
    await tapAndAnswer(tester, 'Sí');

    expect(repository.setBalanceUpdatedAtCalls.single.id, 'a');
    expect(doneCalls, 1);
  });

  testWidgets('does nothing when the confirmation is rejected',
      (tester) async {
    await pumpScreen(tester);
    await tapAndAnswer(tester, 'No');

    expect(repository.setBalanceUpdatedAtCalls, isEmpty);
    expect(doneCalls, 0);
  });

  testWidgets('stays on the screen and reports a failed save', (tester) async {
    repository.writeError = Exception('network down');
    await pumpScreen(tester);
    await tapAndAnswer(tester, 'Sí');

    expect(
      find.text('No se pudo actualizar la fecha del saldo.'),
      findsOneWidget,
    );
    expect(doneCalls, 0);
  });

  testWidgets('is offered only while the amount does not change',
      (tester) async {
    await pumpScreen(tester);

    await tester.enterText(find.byType(TextFormField), '150');
    await tester.pump();
    expect(find.text(_label), findsNothing);

    await tester.enterText(find.byType(TextFormField), '100');
    await tester.pump();
    expect(find.text(_label), findsOneWidget);
  });
}
