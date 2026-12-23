import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/services/app_lock.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/pastel_background.dart';
import 'pin_entry.dart';

/// Menutupi seluruh aplikasi dengan layar kunci saat [AppLock] terkunci, dan mengunci lagi bila
/// aplikasi ditinggal lebih lama dari [AppLock.grace]. Dipasang lewat `MaterialApp.builder`,
/// jadi dialog dan halaman yang sedang terbuka ikut tertutup dan tetap ada setelah dibuka.
class LockGate extends StatefulWidget {
  const LockGate({super.key, required this.child});

  final Widget child;

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  DateTime? _leftAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _leftAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final left = _leftAt;
      _leftAt = null;
      if (left != null && DateTime.now().difference(left) >= AppLock.grace) {
        FocusManager.instance.primaryFocus?.unfocus();
        AppLock.instance.lock();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppLock.instance,
      child: widget.child,
      builder: (context, child) {
        final locked = AppLock.instance.locked;
        return Stack(
          fit: StackFit.expand,
          children: [
            // Selama terkunci, isi aplikasi tidak bisa disentuh, difokus, atau dibaca pembaca layar.
            ExcludeSemantics(
              excluding: locked,
              child: ExcludeFocus(
                excluding: locked,
                child: IgnorePointer(ignoring: locked, child: child),
              ),
            ),
            if (locked) const LockScreen(),
          ],
        );
      },
    );
  }
}

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  @override
  void initState() {
    super.initState();
    if (AppLock.instance.biometricEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _biometric());
    }
  }

  void _biometric() {
    AppLock.instance.unlockWithBiometric(
      title: AppStrings.t('lock.bio_title'),
      subtitle: AppStrings.t('lock.bio_sub'),
      cancel: AppStrings.t('lock.bio_cancel'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AppTheme.themeNotifier, AppStrings.languageNotifier]),
      builder: (context, _) => PastelBackground(
        child: Material(
          type: MaterialType.transparency,
          child: SafeArea(
            child: PinEntry(
              title: AppStrings.t('lock.title'),
              subtitle: AppStrings.t('lock.sub'),
              onBiometric: AppLock.instance.biometricEnabled ? _biometric : null,
              onComplete: (pin) async =>
                  await AppLock.instance.unlock(pin) ? null : AppStrings.t('lock.wrong'),
              footer: Text(
                AppStrings.t('lock.forgot'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, height: 1.45, color: AppColors.textMuted),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
