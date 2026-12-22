import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/logic/first_run.dart';
import '../../core/services/backup_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/haptics.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/pastel_background.dart';
import '../../widgets/paw_tap_layer.dart' show drawPaw;
import '../../widgets/reactive_shiba.dart';

/// Memberi titik ribuan saat mengetik nominal rupiah (1500000 -> 1.500.000).
class RupiahInputFormatter extends TextInputFormatter {
  const RupiahInputFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return TextEditingValue.empty;
    if (digits.length > 13) return oldValue;
    final text = NumberFormat('#,##0', 'id_ID').format(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Perkenalan saat aplikasi pertama kali dibuka, empat langkah:
/// sambutan (bahasa, tema, pulihkan backup), nama, saldo awal dompet, tanggal gajian.
/// Semua langkah boleh dikosongkan atau dilewati.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onDone,
    this.onSave = FirstRun.save,
  });

  final VoidCallback onDone;

  /// Penyimpan hasil; bisa diganti di tes.
  final Future<void> Function(OnboardingData data) onSave;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _steps = 4;

  final _name = TextEditingController();
  final _wallet = TextEditingController();
  final _balance = TextEditingController();
  int _step = 0;
  int _salaryDay = 25;
  bool _salaryTouched = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _wallet.dispose();
    _balance.dispose();
    super.dispose();
  }

  void _go(int step) {
    FocusScope.of(context).unfocus();
    Haptics.tap();
    setState(() => _step = step);
  }

  double? _parseBalance() {
    final raw = AppFormatters.isIdr
        ? _balance.text.replaceAll(RegExp(r'\D'), '')
        : _balance.text.trim();
    return double.tryParse(raw);
  }

  void _error(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.expense),
    );
  }

  /// Menyimpan apa pun yang sudah diisi. [skipped]: tanggal gajian hanya disimpan bila dipilih.
  Future<void> _finish({bool skipped = false}) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final walletName = _wallet.text.trim();
    try {
      await widget.onSave(
        OnboardingData(
          name: _name.text.trim(),
          walletName:
              walletName.isEmpty ? AppStrings.t('onb.wallet_default') : walletName,
          openingBalance: _parseBalance(),
          salaryDay: skipped && !_salaryTouched ? null : _salaryDay,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _error(AppStrings.t('onb.save_failed'));
      return;
    }
    if (!mounted) return;
    Haptics.success();
    widget.onDone();
  }

  Future<void> _restore() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final backup = await BackupService.instance.pickBackupFile();
      if (backup == null || !mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(AppStrings.t('onb.restore_title')),
          content: Text(
            AppStrings.t('onb.restore_body', args: {
              'date': backup.exportedAt == null
                  ? '-'
                  : DateFormat('d MMM yyyy, HH:mm').format(backup.exportedAt!),
              'tx': '${backup.transactionCount}',
              'pots': '${backup.goalCount}',
            }),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(AppStrings.t('common.cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(AppStrings.t('onb.restore_ok')),
            ),
          ],
        ),
      );
      if (ok != true) return;
      await BackupService.instance.restore(backup);
      await FirstRun.markDone();
      if (!mounted) return;
      Haptics.success();
      widget.onDone();
    } catch (e) {
      if (mounted) _error('$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Bahasa dan tema bisa diganti di sini, jadi dengarkan keduanya.
    return ListenableBuilder(
      listenable: Listenable.merge([AppStrings.languageNotifier, AppTheme.themeNotifier]),
      builder: (context, _) => PopScope(
        canPop: _step == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _step > 0 && !_busy) _go(_step - 1);
        },
        child: PastelBackground(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    children: [
                      _header(),
                      Expanded(child: _body(context)),
                      _footer(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Row(
        children: [
          SizedBox(
            width: 88,
            child: _step == 0
                ? null
                : Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      tooltip: AppStrings.t('onb.back'),
                      onPressed: _busy ? null : () => _go(_step - 1),
                      icon: Icon(Icons.arrow_back_rounded, color: AppColors.onSurface),
                    ),
                  ),
          ),
          Expanded(
            child: Semantics(
              label: '${_step + 1} / $_steps',
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _steps; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: CustomPaint(
                        size: const Size(20, 20),
                        painter: _PawDotPainter(
                          i <= _step ? AppColors.accent : AppColors.trackSurface,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 88,
            child: TextButton(
              onPressed: _busy ? null : () => _finish(skipped: true),
              child: Text(
                AppStrings.t('onb.skip'),
                style: TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context) {
    final page = switch (_step) {
      0 => _welcome(),
      1 => _namePage(),
      2 => _balancePage(),
      _ => _salaryPage(),
    };
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (box.maxHeight - 24).clamp(0.0, double.infinity),
          ),
          child: Center(
            child: AnimatedSwitcher(
              duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.medium,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.04),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: KeyedSubtree(key: ValueKey(_step), child: page),
            ),
          ),
        ),
      ),
    );
  }

  Widget _footer() {
    final last = _step == _steps - 1;
    final label = _step == 0
        ? 'onb.start'
        : last
            ? 'onb.finish'
            : 'onb.next';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accent,
            foregroundColor: AppColors.accentText,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(27)),
          ),
          onPressed: _busy ? null : () => last ? _finish() : _go(_step + 1),
          child: Text(
            AppStrings.t(label),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }

  Widget _page({
    required ShibaPose pose,
    required String title,
    required String body,
    required List<Widget> children,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ReactiveShiba(pose: pose, size: 140),
        const SizedBox(height: 16),
        Text(
          AppStrings.t(title),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          AppStrings.t(body),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, height: 1.45, color: AppColors.textMuted),
        ),
        const SizedBox(height: 20),
        ...children,
      ],
    );
  }

  Widget _welcome() {
    return _page(
      pose: ShibaPose.celebrate,
      title: 'onb.welcome_title',
      body: 'onb.welcome_body',
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('onb.language'),
              Row(
                children: [
                  _choice('Indonesia', AppStrings.language == 'id',
                      () => AppStrings.setLanguage('id')),
                  const SizedBox(width: 10),
                  _choice('English', AppStrings.language == 'en',
                      () => AppStrings.setLanguage('en')),
                ],
              ),
              const SizedBox(height: 16),
              _label('onb.theme'),
              Row(
                children: [
                  _choice(AppStrings.t('onb.theme_light'), !AppTheme.isDark,
                      () => AppTheme.setTheme('warm_peach')),
                  const SizedBox(width: 10),
                  _choice(AppStrings.t('onb.theme_dark'), AppTheme.isDark,
                      () => AppTheme.setTheme('dark')),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: _busy ? null : _restore,
          icon: Icon(Icons.restore_rounded, size: 20, color: AppColors.accentOnSoft),
          label: Text(
            AppStrings.t('onb.restore'),
            style: TextStyle(color: AppColors.accentOnSoft, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _namePage() {
    return _page(
      pose: ShibaPose.sit,
      title: 'onb.name_title',
      body: 'onb.name_body',
      children: [
        GlassCard(
          child: TextField(
            controller: _name,
            maxLength: 30,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            onSubmitted: (_) => _go(2),
            decoration: InputDecoration(
              labelText: AppStrings.t('onb.name_label'),
              counterText: '',
            ),
          ),
        ),
      ],
    );
  }

  Widget _balancePage() {
    return _page(
      pose: ShibaPose.sit,
      title: 'onb.balance_title',
      body: 'onb.balance_body',
      children: [
        GlassCard(
          child: Column(
            children: [
              TextField(
                controller: _wallet,
                maxLength: 24,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: AppStrings.t('onb.wallet_label'),
                  hintText: AppStrings.t('onb.wallet_default'),
                  counterText: '',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _balance,
                keyboardType: TextInputType.numberWithOptions(decimal: !AppFormatters.isIdr),
                inputFormatters: [
                  AppFormatters.isIdr
                      ? const RupiahInputFormatter()
                      : FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _go(3),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                decoration: InputDecoration(
                  labelText: AppStrings.t('onb.balance_label'),
                  prefixText: AppFormatters.currencySymbol,
                  hintText: '0',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _salaryPage() {
    return _page(
      pose: ShibaPose.celebrate,
      title: 'onb.salary_title',
      body: 'onb.salary_body',
      children: [
        GlassCard(
          padding: const EdgeInsets.all(12),
          child: GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            children: [for (var d = 1; d <= 31; d++) _dayCell(d)],
          ),
        ),
      ],
    );
  }

  Widget _dayCell(int day) {
    final selected = day == _salaryDay;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.accent : Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Haptics.tap();
            setState(() {
              _salaryDay = day;
              _salaryTouched = true;
            });
          },
          child: Center(
            child: Text(
              '$day',
              style: TextStyle(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? AppColors.accentText : AppColors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String key) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          AppStrings.t(key),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
          ),
        ),
      );

  Widget _choice(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? AppColors.accentSoft : AppColors.cardSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: selected ? AppColors.accent : AppColors.borderSubtle,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              Haptics.tap();
              onTap();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 6),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.accentOnSoft : AppColors.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Penanda langkah berbentuk jejak kaki.
class _PawDotPainter extends CustomPainter {
  _PawDotPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      drawPaw(canvas, size.center(Offset.zero), size.width, color);

  @override
  bool shouldRepaint(covariant _PawDotPainter old) => old.color != color;
}
