import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/services/app_lock.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/haptics.dart';
import '../../widgets/paw_tap_layer.dart' show drawPaw;
import '../../widgets/reactive_shiba.dart';

/// Tampilan mengetik PIN: shiba menutup mata selama angka diketik, titik berbentuk jejak kaki,
/// dan keypad besar. Dipakai layar kunci dan layar pasang PIN.
///
/// [onComplete] dipanggil saat enam angka lengkap; kembalikan teks kesalahan atau null bila benar.
class PinEntry extends StatefulWidget {
  const PinEntry({
    super.key,
    required this.title,
    required this.onComplete,
    this.subtitle,
    this.onBiometric,
    this.footer,
  });

  final String title;
  final String? subtitle;
  final Future<String?> Function(String pin) onComplete;
  final VoidCallback? onBiometric;
  final Widget? footer;

  @override
  State<PinEntry> createState() => _PinEntryState();
}

class _PinEntryState extends State<PinEntry> with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  String _pin = '';
  String? _error;
  bool _busy = false;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _watchWait();
  }

  @override
  void didUpdateWidget(covariant PinEntry old) {
    super.didUpdateWidget(old);
    // Langkah berikutnya (mis. "ulangi PIN"): mulai dari kosong.
    if (old.title != widget.title) _pin = '';
  }

  @override
  void dispose() {
    _tick?.cancel();
    _shake.dispose();
    super.dispose();
  }

  /// Hitung mundur selama masa tunggu akibat terlalu sering salah.
  void _watchWait() {
    if (AppLock.instance.waitTime == Duration.zero || _tick != null) return;
    _tick = Timer.periodic(const Duration(seconds: 1), (t) {
      if (AppLock.instance.waitTime == Duration.zero) {
        t.cancel();
        _tick = null;
        _error = null;
      }
      if (mounted) setState(() {});
    });
  }

  Future<void> _add(String digit) async {
    if (_busy || _pin.length >= AppLock.pinLength || AppLock.instance.waitTime > Duration.zero) {
      return;
    }
    Haptics.tap();
    setState(() {
      _error = null;
      _pin += digit;
    });
    if (_pin.length < AppLock.pinLength) return;

    setState(() => _busy = true);
    // Beri satu bingkai supaya titik keenam terlihat sebelum PIN diperiksa.
    await Future<void>.delayed(const Duration(milliseconds: 60));
    final error = await widget.onComplete(_pin);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _pin = '';
      _error = error;
    });
    if (error != null) {
      Haptics.light();
      _shake.forward(from: 0);
      _watchWait();
    }
  }

  void _delete() {
    if (_busy || _pin.isEmpty) return;
    Haptics.tap();
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final wait = AppLock.instance.waitTime;
    final waiting = wait > Duration.zero;
    final pose = waiting || _error != null
        ? ShibaPose.peekWorried
        : _pin.isNotEmpty
            ? ShibaPose.peekHide
            : ShibaPose.peek;
    final message = waiting
        ? AppStrings.t('lock.wait', args: {'s': '${wait.inSeconds + 1}'})
        : _error ?? widget.subtitle;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ReactiveShiba(pose: pose, size: 128),
              const SizedBox(height: 14),
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 40,
                child: Text(
                  message ?? '',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: waiting || _error != null ? AppColors.expense : AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              AnimatedBuilder(
                animation: _shake,
                builder: (context, child) => Transform.translate(
                  offset: Offset(
                    math.sin(_shake.value * math.pi * 6) * 10 * (1 - _shake.value),
                    0,
                  ),
                  child: child,
                ),
                child: Semantics(
                  label: '${_pin.length} / ${AppLock.pinLength}',
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < AppLock.pinLength; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: CustomPaint(
                            size: const Size(26, 26),
                            painter: _PinPawPainter(
                              i < _pin.length ? AppColors.accent : AppColors.trackSurface,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Opacity(
                opacity: waiting ? 0.4 : 1,
                child: Column(
                  children: [
                    for (final row in const [
                      ['1', '2', '3'],
                      ['4', '5', '6'],
                      ['7', '8', '9'],
                    ])
                      Row(children: [for (final d in row) _key(d, () => _add(d))]),
                    Row(
                      children: [
                        widget.onBiometric == null
                            ? const Expanded(child: SizedBox(height: 66))
                            : _key(
                                AppStrings.t('lock.biometric'),
                                widget.onBiometric!,
                                icon: Icons.fingerprint_rounded,
                              ),
                        _key('0', () => _add('0')),
                        _key(
                          AppStrings.t('common.delete'),
                          _delete,
                          icon: Icons.backspace_outlined,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (widget.footer != null) ...[
                const SizedBox(height: 12),
                widget.footer!,
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _key(String label, VoidCallback onTap, {IconData? icon}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          onTap: onTap,
          child: Material(
            color: icon == null ? AppColors.cardSurface : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                height: 56,
                child: Center(
                  child: icon != null
                      ? Icon(icon, size: 26, color: AppColors.accentOnSoft)
                      : Text(
                          label,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinPawPainter extends CustomPainter {
  _PinPawPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      drawPaw(canvas, size.center(Offset.zero), size.width, color);

  @override
  bool shouldRepaint(covariant _PinPawPainter old) => old.color != color;
}
