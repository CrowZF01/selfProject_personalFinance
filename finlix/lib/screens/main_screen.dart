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

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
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
                    children: screens,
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
            onAddTap: () async {
              final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (context) => const AddTransactionScreen(),
                ),
              );

              if (result == true) {
                if (context.mounted) {
                  Haptics.success();
                  ConfettiBurst.show(context);
                }
                dashboardKey.currentState?.loadData();
                analyticsKey.currentState?.loadData();
                savingsKey.currentState?.loadData();
                profileKey.currentState?.loadData();
                NotificationService.instance.refreshUnreadCount();
              }
            },
          ),
        );
      },
    );
  }
}

