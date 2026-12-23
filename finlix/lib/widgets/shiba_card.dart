import 'dart:async';
import 'package:flutter/material.dart';
import '../core/l10n/app_strings.dart';
import '../core/logic/shiba_day.dart';
import '../core/services/shiba_moments.dart';
import '../core/services/shiba_prefs.dart';
import '../core/theme/app_colors.dart';
import '../models/transaction_model.dart';
import 'glass_card.dart';
import 'paw_tap_layer.dart' show drawPaw;
import 'shiba_scene.dart';

/// Kartu mangkuk makan di Home. Mangkuk terisi setiap kali mencatat; bila lupa, mangkuknya hanya
/// kosong dan shiba menunggu dengan tenang (tidak ada hukuman).
class ShibaCard extends StatefulWidget {
  const ShibaCard({super.key, required this.transactions, this.now});

  final List<TransactionModel> transactions;

  /// Waktu tetap untuk tes; bawaan: jam HP.
  final DateTime? now;

  static const Duration mealTime = Duration(seconds: 6);

  @override
  State<ShibaCard> createState() => _ShibaCardState();
}

class _ShibaCardState extends State<ShibaCard> {
  bool _eating = false;
  bool _awake = false;
  Timer? _mealTimer;
  Timer? _awakeTimer;

  /// Memeriksa pergantian jam selama Home terbuka.
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    ShibaMoments.saved.addListener(_eat);
    if (widget.now == null) {
      _clock = Timer.periodic(const Duration(minutes: 5), (_) {
        ShibaPrefs.refreshDay();
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    ShibaMoments.saved.removeListener(_eat);
    _mealTimer?.cancel();
    _awakeTimer?.cancel();
    _clock?.cancel();
    super.dispose();
  }

  void _eat() {
    _mealTimer?.cancel();
    setState(() => _eating = true);
    _mealTimer = Timer(ShibaCard.mealTime, () {
      if (mounted) setState(() => _eating = false);
    });
  }

  void _wake() {
    if (DayPart.at(widget.now ?? DateTime.now()) != DayPart.night) return;
    _awakeTimer?.cancel();
    setState(() => _awake = true);
    _awakeTimer = Timer(const Duration(seconds: 8), () {
      if (mounted) setState(() => _awake = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([ShibaPrefs.holiday, AppStrings.shibaName]),
      builder: (context, _) => _card(),
    );
  }

  Widget _card() {
    final now = widget.now ?? DateTime.now();
    final bowl = BowlState.compute(widget.transactions, now);
    final part = DayPart.at(now);
    final holiday = ShibaPrefs.holiday.value;
    final activity = shibaActivity(
      part: part,
      fed: bowl.fed,
      eating: _eating,
      awake: _awake,
      holiday: holiday,
    );
    final text = switch (activity) {
      ShibaActivity.eating => AppStrings.t('bowl.eating'),
      ShibaActivity.celebrating => AppStrings.t('bowl.${holiday!.name}'),
      _ when !bowl.fed => AppStrings.t('bowl.empty'),
      _ => AppStrings.t('bowl.fed', args: {'n': '${bowl.todayCount}'}),
    };

    return GlassCard(
      blur: false,
      radius: 24,
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: ShibaScene(
              activity: activity,
              part: part,
              fill: bowl.fill,
              holiday: holiday,
              onTap: _wake,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.t('bowl.title'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        text,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Semantics(
                  label: AppStrings.t(
                    'bowl.week',
                    args: {'n': '${bowl.week.where((d) => d).length}'},
                  ),
                  child: CustomPaint(
                    size: const Size(7 * 17, 18),
                    painter: _WeekPawsPainter(
                      bowl.week,
                      on: AppColors.isDark ? AppColors.accent : const Color(0xFFF0A45E),
                      off: AppColors.trackSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tujuh jejak kaki: berwarna untuk hari yang ada catatannya, paling kanan = hari ini.
class _WeekPawsPainter extends CustomPainter {
  const _WeekPawsPainter(this.week, {required this.on, required this.off});

  final List<bool> week;
  final Color on;
  final Color off;

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / week.length;
    for (var i = 0; i < week.length; i++) {
      drawPaw(canvas, Offset(step * (i + 0.5), size.height / 2), 14, week[i] ? on : off);
    }
  }

  @override
  bool shouldRepaint(covariant _WeekPawsPainter old) =>
      old.week != week || old.on != on || old.off != off;
}
