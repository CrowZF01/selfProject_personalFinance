import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/budget_period.dart';
import '../core/utils/formatters.dart';
import '../core/utils/haptics.dart';
import 'glass_card.dart';

/// Kalender pengeluaran satu periode: makin besar pengeluaran hari itu, makin pekat warnanya.
/// Ketuk tanggal untuk melihat jumlahnya.
class SpendingCalendar extends StatefulWidget {
  const SpendingCalendar({super.key, required this.period, required this.daily});

  final BudgetPeriod period;

  /// Pengeluaran per tanggal (tanpa jam).
  final Map<DateTime, double> daily;

  /// Tingkat warna 0..4 untuk [amount] terhadap pengeluaran harian terbesar [max].
  static int level(double amount, double max) {
    if (amount <= 0 || max <= 0) return 0;
    final r = amount / max;
    if (r > 0.75) return 4;
    if (r > 0.5) return 3;
    if (r > 0.25) return 2;
    return 1;
  }

  @override
  State<SpendingCalendar> createState() => _SpendingCalendarState();
}

class _SpendingCalendarState extends State<SpendingCalendar> {
  DateTime? _selected;

  @override
  void didUpdateWidget(covariant SpendingCalendar old) {
    super.didUpdateWidget(old);
    if (old.period.start != widget.period.start) _selected = null;
  }

  Color _color(int level) => level == 0
      ? AppColors.trackSurface.withValues(alpha: 0.55)
      : Color.lerp(
          AppColors.accentSoft,
          AppColors.isDark ? const Color(0xFFE8A062) : const Color(0xFFD9733A),
          (level - 1) / 3,
        )!;

  @override
  Widget build(BuildContext context) {
    final start = widget.period.start;
    final end = widget.period.end;
    final max = widget.daily.values.fold<double>(0, (m, v) => v > m ? v : m);
    final days = <DateTime>[
      for (var d = start; d.isBefore(end); d = DateTime(d.year, d.month, d.day + 1)) d,
    ];
    final lead = start.weekday - 1; // Senin di kolom pertama
    final cells = <DateTime?>[...List.filled(lead, null), ...days];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    // 1 Januari 2024 adalah hari Senin.
    final heads = [for (var i = 0; i < 7; i++) DateFormat('EEE').format(DateTime(2024, 1, 1 + i))];
    final selected = _selected;
    final now = DateTime.now();

    return GlassCard(
      blur: false,
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.t('cal.title'),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            selected == null
                ? AppStrings.t('cal.hint')
                : '${DateFormat('EEEE, d MMM').format(selected)}: '
                    '${AppFormatters.formatCurrency(widget.daily[selected] ?? 0)}',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected == null ? FontWeight.w500 : FontWeight.w700,
              color: selected == null ? AppColors.textMuted : AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final h in heads)
                Expanded(
                  child: Text(
                    h,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          for (var w = 0; w < cells.length; w += 7)
            Row(
              children: [
                for (final d in cells.sublist(w, w + 7))
                  Expanded(child: _cell(d, max, now)),
              ],
            ),
        ],
      ),
    );
  }

  void _toggle(DateTime day) {
    Haptics.tap();
    setState(() => _selected = _selected == day ? null : day);
  }

  Widget _cell(DateTime? day, double max, DateTime now) {
    if (day == null) return const AspectRatio(aspectRatio: 1, child: SizedBox());
    final amount = widget.daily[day] ?? 0;
    final level = SpendingCalendar.level(amount, max);
    final isToday = day.year == now.year && day.month == now.month && day.day == now.day;
    final isSelected = day == _selected;
    final strong = level >= 3;
    return AspectRatio(
      aspectRatio: 1,
      child: Padding(
        padding: const EdgeInsets.all(2.5),
        child: Semantics(
          button: true,
          selected: isSelected,
          label: '${DateFormat('d MMMM').format(day)}, ${AppFormatters.formatCurrency(amount)}',
          excludeSemantics: true,
          onTap: () => _toggle(day),
          child: GestureDetector(
            onTap: () => _toggle(day),
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _color(level),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: isSelected
                      ? AppColors.onSurface
                      : isToday
                          ? AppColors.accentOnSoft
                          : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: strong
                      ? (AppColors.isDark ? const Color(0xFF2A1A0E) : Colors.white)
                      : AppColors.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
