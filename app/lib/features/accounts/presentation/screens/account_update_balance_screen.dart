import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/app_clock.dart';
import '../../../../core/utils/currency_format.dart';
import '../../../../core/utils/month_range.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/layout/screen_header.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../categories/presentation/view_models/category_view_model.dart';
import '../../../invoices/presentation/view_models/invoice_view_model.dart';
import '../../../services/presentation/view_models/service_view_model.dart';
import '../../../transactions/presentation/view_models/transaction_view_model.dart';
import '../../data/models/account.dart';
import '../view_models/account_view_model.dart';
import '../widgets/balance_comparison_card.dart';
import '../widgets/movements_summary_card.dart';
import '../widgets/pending_movement_persistence.dart';
import '../widgets/pending_movements_section.dart';
import '../widgets/remainder_hint.dart';
import '../widgets/step_badge.dart';

class AccountUpdateBalanceScreen extends StatefulWidget {
  final Account? account;

  final AccountViewModel accountViewModel;

  final CategoryViewModel categoryViewModel;

  final ServiceViewModel serviceViewModel;

  final InvoiceViewModel invoiceViewModel;

  final TransactionViewModel transactionViewModel;

  final String? userId;

  final VoidCallback onDone;

  const AccountUpdateBalanceScreen({
    super.key,
    required this.account,
    required this.accountViewModel,
    required this.categoryViewModel,
    required this.serviceViewModel,
    required this.invoiceViewModel,
    required this.transactionViewModel,
    required this.userId,
    required this.onDone,
  });

  @override
  State<AccountUpdateBalanceScreen> createState() =>
      _AccountUpdateBalanceScreenState();
}

class _AccountUpdateBalanceScreenState
    extends State<AccountUpdateBalanceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _newBalanceController = TextEditingController();

  final _movementsController = PendingMovementsController();

  bool _isSaving = false;

  int _currentStep = 0;

  @override
  void initState() {
    super.initState();
    _newBalanceController.addListener(_onNewBalanceChanged);
    // The screen (not just PendingMovementsSection) needs to rebuild on every
    // change so the "still missing X" helper text and the step-2 summary,
    // both computed here from _movementsController, stay in sync.
    _movementsController.addListener(_onMovementsChanged);
  }

  void _onNewBalanceChanged() {
    if (mounted) setState(() {});
  }

  void _onMovementsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(AccountUpdateBalanceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.account?.id != widget.account?.id) {
      _newBalanceController.clear();
      _currentStep = 0;
    }
  }

  @override
  void dispose() {
    _newBalanceController.removeListener(_onNewBalanceChanged);
    _newBalanceController.dispose();
    _movementsController.removeListener(_onMovementsChanged);
    _movementsController.dispose();
    super.dispose();
  }

  double? _parseAmount(String? raw) => parseBalanceAmount(raw);

  /// The difference (new − previous) that will later have to be justified
  /// with movements. `null` while the field is empty or not a valid number.
  /// Rounded to cents so the double subtraction doesn't leave remainders like
  /// 499.99999… or prevent detecting the "no difference" case.
  double? get _difference {
    final currentBalance = widget.account?.balance;
    if (currentBalance == null) return null;

    final newBalance = _parseAmount(_newBalanceController.text);
    if (newBalance == null) return null;

    final cents = ((newBalance - currentBalance) * 100).round();
    return cents / 100;
  }

  double get _pendingMovementsTotal => _movementsController.total;

  bool get _uncontrolledExpensesEnabled =>
      widget.accountViewModel.uncontrolledExpensesEnabled;

  bool get _canSaveUnjustifiedRemainder {
    final remainder = _unjustifiedRemainder;
    return remainder != null &&
        (_uncontrolledExpensesEnabled || remainder.abs() < kRemainderEpsilon);
  }

  /// Part of the difference that the loaded movements don't cover. `null`
  /// while there is no computable difference (see [_difference]). Positive:
  /// an income is missing; negative: an expense is missing; zero (or very
  /// close, due to cent rounding): the movements fully justify it.
  double? get _unjustifiedRemainder {
    final diff = _difference;
    if (diff == null) return null;

    final cents = ((diff - _pendingMovementsTotal) * 100).round();
    return cents / 100;
  }

  /// Handler for the "Save and update balance" button. Inserts each entry of
  /// [_movementsController] as a real transaction, one at a time and in
  /// order, so it is known which ones were persisted if one fails midway
  /// (those are removed from [_movementsController] before the error is
  /// shown, so a retry doesn't duplicate them).
  ///
  /// If part of the difference is still uncovered, no uncategorized
  /// transaction is created to justify it: [AccountViewModel.applyUncontrolledAdjustment]
  /// is called instead. It adjusts `accounts.balance` directly and
  /// accumulates the same (signed) amount into
  /// `monthly_account_balances.uncontrolled_expenses_total` for the current
  /// month, in a single atomic operation.
  Future<void> _saveAndUpdateBalance() async {
    final account = widget.account;
    final remainder = _unjustifiedRemainder;
    if (account == null ||
        remainder == null ||
        _isSaving ||
        !_canSaveUnjustifiedRemainder) {
      return;
    }

    final confirmed = await showConfirmDialog(context);
    if (!confirmed || !mounted) return;

    setState(() => _isSaving = true);

    final userId = widget.userId ?? '';
    final saved = <PendingMovement>[];

    try {
      for (final movement in _movementsController.movements) {
        await savePendingMovement(
          movement: movement,
          userId: userId,
          accountId: account.id,
          transactionViewModel: widget.transactionViewModel,
          invoiceViewModel: widget.invoiceViewModel,
        );
        saved.add(movement);
      }

      if (remainder.abs() >= kRemainderEpsilon) {
        final now = nowLocal();
        final success =
            await widget.accountViewModel.applyUncontrolledAdjustment(
          userId: userId,
          accountId: account.id,
          amount: remainder,
          month: now.month,
          year: now.year,
        );
        if (!success) {
          throw Exception(
            widget.accountViewModel.errorMessage ??
                'No se pudo guardar el ajuste no declarado.',
          );
        }
        await widget.transactionViewModel.refreshUncontrolledTotals();
      } else {
        // Nothing is left uncovered, so the balance may not have changed and
        // the database wouldn't stamp the date by itself. Marking it also
        // reloads the accounts.
        final marked = await widget.accountViewModel.markBalanceUpdatedAt(
          accountId: account.id,
          at: nowLocal(),
        );
        if (!marked) {
          throw Exception(
            widget.accountViewModel.errorMessage ??
                'No se pudo actualizar la fecha del saldo.',
          );
        }
      }
      if (!mounted) return;

      _movementsController.clear();
      setState(() => _newBalanceController.clear());
      widget.onDone();
    } catch (error) {
      if (!mounted) return;
      _movementsController.removeWhere(saved.contains);
      _showFloatingSnackBar(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Dates the balance as up to date without changing its amount, for when
  /// there were no movements since the last update.
  Future<void> _markBalanceUpToDate() async {
    final account = widget.account;
    if (account == null || _isSaving) return;

    final balanceLabel = formatCurrency(
      account.balance,
      widget.accountViewModel.primaryCurrency,
    );
    final confirmed = await showConfirmDialog(
      context,
      message: 'Confirmás que no hubo movimientos desde la última '
          'actualización. El saldo de ${account.name} seguirá en '
          '$balanceLabel y quedará actualizado a hoy. ¿Querés continuar?',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isSaving = true);
    final marked = await widget.accountViewModel.markBalanceUpdatedAt(
      accountId: account.id,
      at: nowLocal(),
    );
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (!marked) {
      _showFloatingSnackBar(
        widget.accountViewModel.errorMessage ??
            'No se pudo actualizar la fecha del saldo.',
      );
      return;
    }
    _newBalanceController.clear();
    widget.onDone();
  }

  void _showFloatingSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1E2922),
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(
            color: AppColors.authCardBorder,
            width: 1,
          ),
        ),
        content: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.error,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: AppColors.authTextPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepContent(
    Account account,
    String currency,
    String currencySymbol,
  ) {
    switch (_currentStep) {
      case 0:
        return BalanceComparisonCard(
          previousBalance: account.balance,
          currency: currency,
          difference: _difference,
          amountField: BalanceAmountField(
            controller: _newBalanceController,
            currencySymbol: currencySymbol,
          ),
        );
      case 1:
        final remainder = _unjustifiedRemainder;
        return PendingMovementsSection(
          controller: _movementsController,
          currentAccount: account,
          accountViewModel: widget.accountViewModel,
          categoryViewModel: widget.categoryViewModel,
          serviceViewModel: widget.serviceViewModel,
          invoiceViewModel: widget.invoiceViewModel,
          currency: currency,
          enabled: !_isSaving,
          dateRange: currentMonthRange(),
          existingTransactions: widget.transactionViewModel.allTransactions,
          helperText: remainder == null
              ? null
              : RemainderHint(
                  remainder: remainder,
                  currency: currency,
                  uncontrolledExpensesEnabled: _uncontrolledExpensesEnabled,
                ),
        );
      case 2:
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_movementsController.isNotEmpty) ...[
              const Text(
                'Movimientos cargados',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.authTextPrimary,
                ),
              ),
              const SizedBox(height: 12),
              PendingMovementsReadOnlyList(
                movements: _movementsController.movements,
                currency: currency,
              ),
              const SizedBox(height: 20),
            ],
            MovementsSummaryCard(
              total: _pendingMovementsTotal,
              remainder: _unjustifiedRemainder,
              currency: currency,
              uncontrolledExpensesEnabled: _uncontrolledExpensesEnabled,
            ),
          ],
        );
    }
  }

  Widget _buildAccountHero(Account account) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.authCardFill,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.authCardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.authAccent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.authAccent.withValues(alpha: 0.30),
              ),
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              size: 22,
              color: AppColors.authAccent,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  account.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.authTextPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Actualización periódica de saldo',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.authTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StepBadge(step: _currentStep + 1, total: 3),
        ],
      ),
    );
  }

  Widget _buildStepNav() {
    final isFirstStep = _currentStep == 0;
    final isLastStep = _currentStep == 2;

    final backButton = SecondaryButton(
      label: 'Atrás',
      labelStyle: const TextStyle(fontWeight: FontWeight.w700),
      padding: const EdgeInsets.symmetric(vertical: 16),
      onPressed: _isSaving ? null : () => setState(() => _currentStep -= 1),
    );

    final nextButton = PrimaryButton(
      label: !isLastStep ? 'Siguiente' : 'Guardar',
      labelStyle: const TextStyle(fontWeight: FontWeight.w700),
      disabledAlpha: 0.4,
      padding: const EdgeInsets.symmetric(vertical: 16),
      isLoading: isLastStep && _isSaving,
      onPressed: !isLastStep
          ? (_isSaving || (isFirstStep && _difference == null)
              ? null
              : () => setState(() => _currentStep += 1))
          : (_isSaving || !_canSaveUnjustifiedRemainder
              ? null
              : _saveAndUpdateBalance),
    );

    if (isFirstStep) {
      final diff = _difference;
      final keepsAmount = (diff == null || diff == 0) &&
          !_movementsController.isNotEmpty;
      return Column(
        children: [
          SizedBox(width: double.infinity, child: nextButton),
          if (_uncontrolledExpensesEnabled && diff != null && diff != 0) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SecondaryButton(
                label: 'Guardar sin justificar movimientos',
                labelStyle: const TextStyle(fontWeight: FontWeight.w600),
                padding: const EdgeInsets.symmetric(vertical: 16),
                disabledAlpha: 0.4,
                onPressed: _isSaving ? null : _saveAndUpdateBalance,
              ),
            ),
          ],
          if (keepsAmount) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SecondaryButton(
                label: 'No hubo movimientos desde la última actualización',
                labelStyle: const TextStyle(fontWeight: FontWeight.w600),
                padding: const EdgeInsets.symmetric(vertical: 16),
                disabledAlpha: 0.4,
                onPressed: _isSaving ? null : _markBalanceUpToDate,
              ),
            ),
          ],
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: backButton),
        const SizedBox(width: 12),
        Expanded(child: nextButton),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    final currency = widget.accountViewModel.primaryCurrency;
    final currencySymbol =
        NumberFormat.currency(locale: 'es_ES', name: currency).currencySymbol;

    return SafeArea(
      top: false,
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            if (_isSaving)
              const LinearProgressIndicator(
                backgroundColor: AppColors.authCardBorder,
                color: AppColors.authAccent,
                minHeight: 3,
              ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                    children: [
                      ScreenHeader(
                        title: 'Actualizar saldo',
                        subtitle:
                            'Ingresa el nuevo saldo de tu cuenta y agrega los movimientos '
                            'que justifiquen la diferencia.',
                        size: ScreenHeaderSize.compact,
                        onBack: widget.onDone,
                        backEnabled: !_isSaving,
                      ),
                      if (account != null) ...[
                        const SizedBox(height: 20),
                        _buildAccountHero(account),
                        const SizedBox(height: 20),
                        _buildStepContent(account, currency, currencySymbol),
                        const SizedBox(height: 24),
                        _buildStepNav(),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
