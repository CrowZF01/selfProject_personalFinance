import 'dart:ui' as ui;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/logic/period_recap.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/budget_period.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/haptics.dart';
import '../../widgets/pastel_background.dart';
import '../../widgets/reactive_shiba.dart';
import '../../widgets/sticker_icon.dart';
import '../../widgets/sub_page.dart';

/// Rekap satu periode dalam beberapa kartu yang digeser. Kartu terakhir adalah ringkasan yang
/// bisa disimpan sebagai gambar.
class PeriodRecapScreen extends StatefulWidget {
  const PeriodRecapScreen({super.key, required this.recap, required this.period});

  final PeriodRecap recap;
  final BudgetPeriod period;

  @override
  State<PeriodRecapScreen> createState() => _PeriodRecapScreenState();
}

class _PeriodRecapScreenState extends State<PeriodRecapScreen> {
  final _pages = PageController();
  final _summaryKey = GlobalKey();
  int _page = 0;
  bool _saving = false;

  PeriodRecap get r => widget.recap;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _saveImage() async {
    if (_saving) return;
    final messenger = ScaffoldMessenger.of(context);
    final ratio = MediaQuery.devicePixelRatioOf(context).clamp(2.0, 4.0);
    setState(() => _saving = true);
    try {
      final boundary =
          _summaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: ratio);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final uri = await FilePicker.saveFile(
        fileName: 'finlix_rekap_${DateFormat('yyyyMMdd').format(widget.period.start)}.png',
        bytes: data!.buffer.asUint8List(),
        mimeType: 'image/png',
        dialogTitle: AppStrings.t('recap.save'),
      );
      if (uri != null) {
        Haptics.success();
        messenger.showSnackBar(SnackBar(content: Text(AppStrings.t('recap.saved'))));
      }
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(AppStrings.t('recap.save_failed')),
          backgroundColor: AppColors.expense,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[
      _spent(),
      if (r.categoryTotals.isNotEmpty) _topCategory(),
      if (r.biggest != null) _biggest(),
      _habit(),
      _summary(),
    ];
    final last = _page >= cards.length - 1;

    return PastelBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: AppColors.onSurface,
          title: Text(
            AppStrings.t('recap.title'),
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    for (final c in cards)
                      Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: c,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < cards.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _page ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _page ? AppColors.accent : AppColors.trackSurface,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                child: PrimaryButton(
                  label: AppStrings.t(last ? 'recap.save' : 'onb.next'),
                  onPressed: _saving
                      ? null
                      : last
                          ? _saveImage
                          : () => _pages.nextPage(
                                duration: const Duration(milliseconds: 320),
                                curve: Curves.easeOutCubic,
                              ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card({required Color color, required List<Widget> children}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(32),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      );

  Widget _small(String text) => Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 14.5,
          height: 1.45,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface.withValues(alpha: 0.78),
        ),
      );

  Widget _big(String text) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
            color: AppColors.onSurface,
          ),
        ),
      );

  Widget _spent() {
    final change = r.changePct;
    final key = change == null
        ? 'recap.no_compare'
        : change < -0.5
            ? 'recap.less'
            : change > 0.5
                ? 'recap.more'
                : 'recap.same';
    return _card(
      color: AppColors.accentSoft,
      children: [
        ReactiveShiba(
          pose: change != null && change < 0 ? ShibaPose.celebrate : ShibaPose.sit,
          size: 160,
        ),
        const SizedBox(height: 18),
        _small(AppStrings.t('recap.spent', args: {'period': widget.period.label()})),
        const SizedBox(height: 6),
        _big(AppFormatters.formatCurrency(r.expense)),
        const SizedBox(height: 10),
        _small(AppStrings.t(key, args: {'pct': (change ?? 0).abs().toStringAsFixed(0)})),
      ],
    );
  }

  Widget _topCategory() {
    final top = r.categoryTotals.first;
    final pct = r.expense <= 0 ? 0 : top.value / r.expense * 100;
    return _card(
      color: AppColors.peachSoft,
      children: [
        StickerIcon.category(top.key, size: 110),
        const SizedBox(height: 20),
        _small(AppStrings.t('recap.top_cat')),
        const SizedBox(height: 6),
        _big(AppStrings.category(top.key)),
        const SizedBox(height: 10),
        _small(AppStrings.t('recap.top_cat_detail', args: {
          'amount': AppFormatters.formatCurrency(top.value),
          'pct': pct.toStringAsFixed(0),
        })),
      ],
    );
  }

  Widget _biggest() {
    final tx = r.biggest!;
    return _card(
      color: AppColors.mintAccentBg,
      children: [
        const ReactiveShiba(pose: ShibaPose.peekWorried, size: 140),
        const SizedBox(height: 18),
        _small(AppStrings.t('recap.biggest')),
        const SizedBox(height: 6),
        _big(AppFormatters.formatCurrency(tx.amount)),
        const SizedBox(height: 10),
        _small('${tx.title}\n${DateFormat('EEEE, d MMMM').format(tx.date)}'),
      ],
    );
  }

  Widget _habit() {
    final day = r.priciestDay;
    return _card(
      color: AppColors.accentSoft,
      children: [
        const ReactiveShiba(pose: ShibaPose.celebrate, size: 160),
        const SizedBox(height: 18),
        _small(AppStrings.t('recap.habit')),
        const SizedBox(height: 6),
        _big(AppStrings.t('recap.days', args: {'n': '${r.daysLogged}'})),
        const SizedBox(height: 10),
        _small(AppStrings.t('recap.tx_count', args: {'n': '${r.transactionCount}'})),
        if (day != null)
          _small(AppStrings.t('recap.priciest_day', args: {
            'day': DateFormat('EEEE, d MMM').format(day.key),
          })),
      ],
    );
  }

  /// Kartu yang disimpan sebagai gambar: latar pekat supaya tidak tembus pandang.
  Widget _summary() {
    Widget line(String label, String value, {Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Expanded(child: Text(label, style: TextStyle(color: AppColors.textMuted))),
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: color ?? AppColors.onSurface,
                ),
              ),
            ],
          ),
        );

    return RepaintBoundary(
      key: _summaryKey,
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(28),
        ),
        child: DefaultTextStyle.merge(
          style: const TextStyle(fontSize: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'FinLix',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.accentOnSoft,
                          ),
                        ),
                        Text(
                          widget.period.label(),
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  ReactiveShiba(
                    pose: r.saved >= 0 ? ShibaPose.celebrate : ShibaPose.sit,
                    size: 86,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              line(AppStrings.t('common.income'), AppFormatters.formatCurrency(r.income),
                  color: AppColors.income),
              line(AppStrings.t('common.expense'), AppFormatters.formatCurrency(r.expense),
                  color: AppColors.expense),
              line(AppStrings.t('recap.difference'), AppFormatters.formatCurrency(r.saved)),
              if (r.categoryTotals.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  AppStrings.t('recap.top3'),
                  style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.onSurface),
                ),
                const SizedBox(height: 4),
                for (final e in r.categoryTotals.take(3))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        StickerIcon.category(e.key, size: 30),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            AppStrings.category(e.key),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                        Text(
                          AppFormatters.formatCurrency(e.value),
                          style: TextStyle(color: AppColors.onSurface),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
