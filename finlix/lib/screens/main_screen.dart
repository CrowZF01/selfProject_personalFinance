import 'package:flutter/material.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/custom_bottom_nav_bar.dart';
import '../widgets/walking_shiba.dart';
import '../core/utils/haptics.dart';
import 'dashboard/dashboard_screen.dart';
import 'analytics/analytics_screen.dart';
import 'savings/savings_screen.dart';
import 'profile/profile_screen.dart';
import 'transactions/add_transaction_screen.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_motion.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../core/services/notification_service.dart';
import '../core/services/app_actions.dart';
import '../core/services/app_lock.dart';
import '../core/services/recurring_runner.dart';
import '../core/services/shiba_moments.dart';
import '../core/services/shiba_prefs.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  int _currentIndex = 0;

  /// Tanggal saat data terakhir dimuat; berbeda berarti hari sudah berganti.
  DateTime _loadedDay = DateUtils.dateOnly(DateTime.now());
  late final AnimationController _tabFade = AnimationController(
    vsync: this,
    duration: AppMotion.fast,
    value: 1,
  );
  late final Animation<double> _tabOpacity =
      CurvedAnimation(parent: _tabFade, curve: AppMotion.standard);
  late final Animation<Offset> _tabSlide = Tween<Offset>(
    begin: const Offset(0, 0.018),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _tabFade, curve: AppMotion.enter));

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppActions.pending.removeListener(_runPending);
    AppLock.instance.removeListener(_runPending);
    RecurringRunner.created.removeListener(_announceRecurring);
    _tabFade.dispose();
    super.dispose();
  }
  GlobalKey<DashboardScreenState>? _dashboardKey;
  GlobalKey<AnalyticsScreenState>? _analyticsKey;
  GlobalKey<SavingsScreenState>? _savingsKey;
  GlobalKey<ProfileScreenState>? _profileKey;

  @override
  void initState() {
    super.initState();
    NotificationService.instance.refreshUnreadCount();
    WidgetsBinding.instance.addObserver(this);
    AppActions.pending.addListener(_runPending);
    AppLock.instance.addListener(_runPending);
    RecurringRunner.created.addListener(_announceRecurring);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _announceRecurring();
      _runPending();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshAfterResume();
  }

  /// Aplikasi dibuka lagi (mungkin sudah ganti hari): catat yang jatuh tempo, segarkan widget HP.
  Future<void> _refreshAfterResume() async {
    ShibaPrefs.refreshDay();
    final created = await RecurringRunner.run();
    if (!mounted) return;
    // Hari berganti: jatah harian, sapaan, dan periode budget ikut dihitung ulang.
    if (created > 0 || _loadedDay != DateUtils.dateOnly(DateTime.now())) {
      _reloadAll();
    } else {
      NotificationService.instance.refreshUnreadCount();
    }
  }

  void _reloadAll() {
    _loadedDay = DateUtils.dateOnly(DateTime.now());
    dashboardKey.currentState?.loadData();
    analyticsKey.currentState?.loadData();
    savingsKey.currentState?.loadData();
    profileKey.currentState?.loadData();
    NotificationService.instance.refreshUnreadCount();
  }

  void _announceRecurring() {
    final n = RecurringRunner.created.value;
    if (n == 0 || !mounted) return;
    RecurringRunner.created.value = 0;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.t('rec.recorded', args: {'n': '$n'}))),
    );
  }

  /// Menjalankan permintaan dari widget/notifikasi setelah kunci terbuka.
  void _runPending() {
    if (!mounted || AppLock.instance.locked) return;
    if (AppActions.pending.value == null) return;
    // Jangan menumpuk halaman Catat di atas halaman lain yang sedang dibuka.
    if (ModalRoute.of(context)?.isCurrent == false) {
      AppActions.take();
      return;
    }
    if (AppActions.take() == AppActions.add) _openAdd();
  }

  Future<void> _openAdd() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddTransactionScreen()),
    );
    if (result != true || !mounted) return;
    Haptics.success();
    ConfettiBurst.show(context);
    await RecurringRunner.run();
    if (!mounted) return;
    _reloadAll();
    ShibaMoments.saved.value++;
  }

  GlobalKey<DashboardScreenState> get dashboardKey =>
      _dashboardKey ??= GlobalKey<DashboardScreenState>();
  GlobalKey<AnalyticsScreenState> get analyticsKey =>
      _analyticsKey ??= GlobalKey<AnalyticsScreenState>();
  GlobalKey<SavingsScreenState> get savingsKey =>
      _savingsKey ??= GlobalKey<SavingsScreenState>();
  GlobalKey<ProfileScreenState> get profileKey =>
      _profileKey ??= GlobalKey<ProfileScreenState>();

  void _switchTab(int index) {
    if (_currentIndex != index) {
      setState(() {
        _currentIndex = index;
      });
      if (!AppMotion.reduced(context)) _tabFade.forward(from: 0);
    }
    if (index == 0) {
      dashboardKey.currentState?.loadData();
    } else if (index == 1) {
      analyticsKey.currentState?.loadData();
    } else if (index == 2) {
      savingsKey.currentState?.loadData();
    } else if (index == 3) {
      profileKey.currentState?.loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        AppFormatters.currencyNotifier,
        AppTheme.themeNotifier,
        AppStrings.languageNotifier,
        AppStrings.shibaName,
      ]),
      builder: (context, _) {
        final screens = [
          DashboardScreen(
            key: dashboardKey,
            onHomeTap: () => _switchTab(0),
            onProfileTap: () => _switchTab(3),
            onNavigateTab: _switchTab,
          ),
          AnalyticsScreen(
            key: analyticsKey,
            onHomeTap: () => _switchTab(0),
            onProfileTap: () => _switchTab(3),
            onNavigateTab: _switchTab,
          ),
          SavingsScreen(
            key: savingsKey,
            onHomeTap: () => _switchTab(0),
            onProfileTap: () => _switchTab(3),
            onNavigateTab: _switchTab,
          ),
          ProfileScreen(
            key: profileKey,
            onHomeTap: () => _switchTab(0),
            onProfileTap: () => _switchTab(3),
            onNavigateTab: _switchTab,
          ),
        ];

        return Scaffold(
          backgroundColor: AppColors.background,
          extendBody: true,
          body: Stack(
            fit: StackFit.expand,
            children: [
              // Pergantian tab: memudar sambil naik tipis.
              FadeTransition(
                opacity: _tabOpacity,
                child: SlideTransition(
                  position: _tabSlide,
                  child: IndexedStack(
                    index: _currentIndex,
                    // Tab yang tidak terlihat berhenti bergerak.
                    children: [
                      for (var i = 0; i < screens.length; i++)
                        TickerMode(enabled: i == _currentIndex, child: screens[i]),
                    ],
                  ),
                ),
              ),
              // Shiba berjalan melintas di atas bilah navigasi (dekorasi, tidak menerima ketukan).
              WalkingShiba(
                size: 132,
                bottomOffset: 68 + MediaQuery.viewPaddingOf(context).bottom,
              ),
            ],
          ),
          bottomNavigationBar: CustomBottomNavBar(
            currentIndex: _currentIndex,
            onTap: _switchTab,
            onAddTap: _openAdd,
          ),
        );
      },
    );
  }
}

