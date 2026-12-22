import 'package:flutter/material.dart';
import '../../core/theme/app_motion.dart';
import '../../widgets/confetti_burst.dart';
import '../main_screen.dart';
import 'onboarding_screen.dart';
import 'splash_intro.dart';

/// Pintu masuk aplikasi: animasi pembuka di atas, lalu perkenalan (sekali saja) atau Home.
/// Layar di bawah dibangun sejak awal, jadi datanya sudah siap saat animasi memudar.
class StartupGate extends StatefulWidget {
  const StartupGate({super.key, required this.showOnboarding, this.home});

  final bool showOnboarding;

  /// Layar utama; bisa diganti di tes. Bawaan: [MainScreen].
  final Widget? home;

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> {
  late bool _onboarding = widget.showOnboarding;
  bool _intro = true;

  void _finishOnboarding() {
    setState(() => _onboarding = false);
    ConfettiBurst.show(context);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSwitcher(
          duration: AppMotion.medium,
          layoutBuilder: (current, previous) => Stack(
            fit: StackFit.expand,
            children: [...previous, ?current],
          ),
          child: _onboarding
              ? OnboardingScreen(
                  key: const ValueKey('onboarding'),
                  onDone: _finishOnboarding,
                )
              : KeyedSubtree(
                  key: const ValueKey('home'),
                  child: widget.home ?? const MainScreen(),
                ),
        ),
        if (_intro)
          SplashIntro(
            onDone: () {
              if (mounted) setState(() => _intro = false);
            },
          ),
      ],
    );
  }
}
