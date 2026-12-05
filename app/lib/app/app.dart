import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/app_info.dart';
import '../core/diagnostics/crashlytics_error_reporter.dart';
import '../features/accounts/data/repositories/account_repository.dart';
import '../features/accounts/data/repositories/monthly_balance_repository.dart';
import '../features/accounts/data/services/account_service.dart';
import '../features/accounts/data/services/monthly_balance_service.dart';
import '../features/accounts/presentation/view_models/account_view_model.dart';
import '../features/accounts/presentation/view_models/monthly_balance_view_model.dart';
import '../features/auth/data/repositories/auth_repository.dart';
import '../features/auth/data/repositories/preferences_repository.dart';
import '../features/auth/data/services/auth_service.dart';
import '../features/auth/presentation/view_models/auth_view_model.dart';
import '../features/auth/presentation/view_models/preferences_view_model.dart';
import '../features/categories/data/repositories/category_repository.dart';
import '../features/categories/data/services/category_service.dart';
import '../features/categories/presentation/view_models/category_view_model.dart';
import '../features/comparison/presentation/view_models/month_comparison_view_model.dart';
import '../features/home/data/services/biometric_service.dart';
import '../features/home/presentation/screens/lock_screen.dart';
import '../features/home/presentation/view_models/app_lock_view_model.dart';
import '../features/home/presentation/widgets/app_lock_gate.dart';
import '../features/invoices/data/repositories/invoice_repository.dart';
import '../features/invoices/data/services/invoice_service.dart';
import '../features/invoices/presentation/view_models/invoice_view_model.dart';
import '../features/notifications/data/repositories/device_token_repository.dart';
import '../features/notifications/data/services/device_token_service.dart';
import '../features/notifications/data/services/foreground_push_presenter.dart';
import '../features/notifications/data/services/local_notifications_service.dart';
import '../features/notifications/data/services/push_messaging_service.dart';
import '../features/notifications/data/services/push_token_registrar.dart';
import '../features/notifications/presentation/view_models/notifications_view_model.dart';
import '../features/services/data/repositories/service_repository.dart';
import '../features/services/data/services/service_service.dart';
import '../features/services/presentation/view_models/service_view_model.dart';
import '../features/transactions/data/repositories/transaction_repository.dart';
import '../features/transactions/data/services/transaction_service.dart';
import '../features/transactions/presentation/view_models/transaction_view_model.dart';
import 'router.dart';
import 'theme/app_colors.dart';
import 'theme/app_system_ui.dart';
import 'theme/app_theme.dart';

class LumaApp extends StatefulWidget {
  final String? pendingUpdateMessage;

  const LumaApp({super.key, this.pendingUpdateMessage});

  @override
  State<LumaApp> createState() => _LumaAppState();
}

class _LumaAppState extends State<LumaApp> with WidgetsBindingObserver {
  late final AuthViewModel _authViewModel;
  late final AccountViewModel _accountViewModel;
  late final TransactionViewModel _transactionViewModel;
  late final CategoryViewModel _categoryViewModel;
  late final MonthlyBalanceViewModel _monthlyBalanceViewModel;
  late final ServiceViewModel _serviceViewModel;
  late final InvoiceViewModel _invoiceViewModel;
  late final MonthComparisonViewModel _comparisonViewModel;
  late final PreferencesViewModel _preferencesViewModel;
  late final BiometricService _biometricService;
  late final AppLockViewModel _appLockViewModel;
  late final NotificationsViewModel _notificationsViewModel;
  late final Listenable _lockGateListenable =
      Listenable.merge([_authViewModel, _appLockViewModel]);
  late final _router = buildAppRouter(
    authViewModel: _authViewModel,
    accountViewModel: _accountViewModel,
    transactionViewModel: _transactionViewModel,
    categoryViewModel: _categoryViewModel,
    monthlyBalanceViewModel: _monthlyBalanceViewModel,
    serviceViewModel: _serviceViewModel,
    invoiceViewModel: _invoiceViewModel,
    comparisonViewModel: _comparisonViewModel,
    preferencesViewModel: _preferencesViewModel,
    appLockViewModel: _appLockViewModel,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final client = Supabase.instance.client;

    final authRepository = AuthRepository(AuthService(client));
    _authViewModel = AuthViewModel(
      authRepository,
      reporter: CrashlyticsErrorReporter.create,
    );

    // Must exist before AccountViewModel (currency preference).
    _preferencesViewModel = PreferencesViewModel(PreferencesRepository());
    _preferencesViewModel.loadPreferences();

    // Not awaited: a slow call shouldn't delay the first frame.
    final pushMessaging = PushMessagingService();
    _notificationsViewModel = NotificationsViewModel(
      preferencesViewModel: _preferencesViewModel,
      authViewModel: _authViewModel,
      pushTokenRegistrar: PushTokenRegistrar(
        messaging: pushMessaging,
        tokens: DeviceTokenRepository(DeviceTokenService(client)),
        reporter: CrashlyticsErrorReporter.create,
      ),
      foregroundPushPresenter: ForegroundPushPresenter(
        messaging: pushMessaging,
        notifications: LocalNotificationsService(),
        reporter: CrashlyticsErrorReporter.create,
      ),
    );
    _notificationsViewModel.initialize();

    final accountRepository = AccountRepository(AccountService(client));
    _accountViewModel =
        AccountViewModel(accountRepository, _preferencesViewModel);

    final monthlyBalanceRepository =
        MonthlyBalanceRepository(MonthlyBalanceService(client));
    _monthlyBalanceViewModel =
        MonthlyBalanceViewModel(monthlyBalanceRepository);

    final transactionRepository =
        TransactionRepository(TransactionService(client));
    _transactionViewModel =
        TransactionViewModel(transactionRepository, monthlyBalanceRepository);

    final categoryRepository = CategoryRepository(CategoryService(client));
    _categoryViewModel = CategoryViewModel(categoryRepository);

    final serviceRepository = ServiceRepository(ServiceService(client));
    _serviceViewModel = ServiceViewModel(serviceRepository);

    final invoiceRepository = InvoiceRepository(InvoiceService(client));
    _invoiceViewModel =
        InvoiceViewModel(invoiceRepository, _transactionViewModel);

    _comparisonViewModel = MonthComparisonViewModel(
      transactionRepository,
      monthlyBalanceRepository,
    );

    _biometricService = BiometricService();
    _appLockViewModel = AppLockViewModel(
      biometricService: _biometricService,
      preferencesViewModel: _preferencesViewModel,
      authViewModel: _authViewModel,
    );
    _appLockViewModel.initialize();

    _authViewModel.addListener(_onAuthChanged);
    if (_authViewModel.isAuthenticated) {
      _loadUserData();
    }

    final pendingMessage = widget.pendingUpdateMessage;
    if (pendingMessage != null) {
      // Wait for the first frame so the router's Navigator is mounted.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showUpdateAvailableDialog(pendingMessage);
      });
    }
  }

  void _onAuthChanged() {
    if (_authViewModel.isAuthenticated) {
      _loadUserData();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
        _appLockViewModel.onAppPaused();
      case AppLifecycleState.resumed:
        _appLockViewModel.onAppResumed();
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        break;
    }
  }

  // While the lock layer is up, back must not pop the screens hidden below.
  // Leaving the app is what back does on the first screen anyway.
  @override
  Future<bool> didPopRoute() async {
    if (!_isLockLayerVisible) return false;
    await SystemNavigator.pop();
    return true;
  }

  bool get _isLockLayerVisible =>
      _authViewModel.isAuthenticated && _appLockViewModel.isLocked;

  void _loadUserData() {
    _accountViewModel.loadAccounts();
    _transactionViewModel.loadCurrentMonth();
    _categoryViewModel.loadCategories();
    _monthlyBalanceViewModel.checkCurrentMonth();
    _serviceViewModel.loadServices();
    _invoiceViewModel.loadInvoices();
  }

  // No action button by design: dismissed by tapping outside or going back.
  void _showUpdateAvailableDialog(String message) {
    final context = _router.routerDelegate.navigatorKey.currentContext;
    if (context == null) return;
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.authBackgroundTop,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.authCardBorder),
        ),
        icon: const Icon(
          Icons.system_update_rounded,
          color: AppColors.authAccent,
        ),
        title: const Text(
          'Hay una actualización disponible',
          style: TextStyle(
            color: AppColors.authTextPrimary,
            fontWeight: FontWeight.w700,
          ),
          textAlign: TextAlign.center,
        ),
        content: Text(
          message,
          style: const TextStyle(color: AppColors.authTextSecondary),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authViewModel.removeListener(_onAuthChanged);
    _authViewModel.dispose();
    _accountViewModel.dispose();
    _transactionViewModel.dispose();
    _categoryViewModel.dispose();
    _monthlyBalanceViewModel.dispose();
    _serviceViewModel.dispose();
    _invoiceViewModel.dispose();
    _comparisonViewModel.dispose();
    _preferencesViewModel.dispose();
    _appLockViewModel.dispose();
    _notificationsViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _router,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: appStatusBarStyle,
        child: AppLockGate(
          listenable: _lockGateListenable,
          isLocked: () => _isLockLayerVisible,
          lockBuilder: (_) => LockScreen(
            viewModel: _appLockViewModel,
            authViewModel: _authViewModel,
          ),
          child: child!,
        ),
      ),
    );
  }
}
