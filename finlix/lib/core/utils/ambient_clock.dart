import 'dart:async';
import 'package:flutter/widgets.dart';

/// Jam bersama untuk gerak hias yang berjalan terus (jejak kaki di latar, napas dan ekor shiba).
///
/// Berdetak 30 kali per detik, bukan mengikuti kecepatan layar (60 atau 120 kali), karena gerak
/// sepelan ini tetap terlihat mulus dan HP bekerja jauh lebih ringan. Jamnya berhenti sendiri saat
/// tidak ada yang menyimak dan saat aplikasi tidak terlihat.
class AmbientClock extends ChangeNotifier with WidgetsBindingObserver {
  AmbientClock._();

  static final AmbientClock instance = AmbientClock._();

  static const Duration tick = Duration(milliseconds: 33);

  Timer? _timer;
  double _seconds = 0;
  bool _visible = true;

  /// Posisi 0..1 di dalam putaran sepanjang [period] detik.
  double phase(double period) => (_seconds / period) % 1.0;

  /// Gerak hias boleh jalan di sini: tab atau halamannya sedang terbuka.
  static bool runsIn(BuildContext context) => TickerMode.valuesOf(context).enabled;

  @override
  void addListener(VoidCallback listener) {
    if (!hasListeners) {
      WidgetsBinding.instance.addObserver(this);
      final state = WidgetsBinding.instance.lifecycleState;
      _visible = state == null || _isVisible(state);
    }
    super.addListener(listener);
    _sync();
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!hasListeners) WidgetsBinding.instance.removeObserver(this);
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _visible = _isVisible(state);
    _sync();
  }

  static bool _isVisible(AppLifecycleState state) =>
      state == AppLifecycleState.resumed || state == AppLifecycleState.inactive;

  void _sync() {
    final run = hasListeners && _visible;
    if (run && _timer == null) {
      final start = _seconds;
      _timer = Timer.periodic(tick, (timer) {
        // `timer.tick` ikut menghitung detak yang terlewat, jadi kecepatannya tetap.
        _seconds = start + timer.tick * tick.inMilliseconds / 1000;
        notifyListeners();
      });
    } else if (!run && _timer != null) {
      _timer!.cancel();
      _timer = null;
    }
  }
}
