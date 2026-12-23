import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/database/db_helper.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/account_model.dart';
import '../../models/savings_goal_model.dart';
import '../../widgets/sub_page.dart' show PillChoice;
import '../../core/l10n/app_strings.dart';
import '../../core/utils/haptics.dart';
import '../../widgets/confetti_burst.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/pastel_background.dart';
import '../../widgets/pot_jar.dart';
import '../../widgets/shiba_mascot.dart';
import '../../widgets/reactive_shiba.dart';
import '../../widgets/sticker_icon.dart';
import '../../widgets/notification_bell_button.dart';
import '../../core/services/notification_service.dart';

class SavingsScreen extends StatefulWidget {
  final VoidCallback? onHomeTap;
  final VoidCallback? onProfileTap;
  final void Function(int tabIndex)? onNavigateTab;

  const SavingsScreen({
    super.key,
    this.onHomeTap,
    this.onProfileTap,
    this.onNavigateTab,
  });

  @override
  State<SavingsScreen> createState() => SavingsScreenState();
}

class SavingsScreenState extends State<SavingsScreen> {
  bool _isRoundUpsEnabled = true;
  List<SavingsGoalModel> _goals = [];
  List<AccountModel> _accounts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  /// Memuat data tabungan dari SQLite
  Future<void> loadData() async {
    setState(() => _isLoading = true);
    try {
      // Seed default pots jika tabel kosong
      // await DbHelper.instance.seedDefaultSavingsGoalsIfEmpty();
      final data = await DbHelper.instance.getAllSavingsGoals();
      final accounts = await DbHelper.instance.getAccounts();
      NotificationService.instance.refreshUnreadCount();
      if (mounted) {
        setState(() {
          _goals = data;
          _accounts = accounts;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _formatCompact(double? amount) {
    return AppFormatters.formatCompact(amount);
  }

  @override
  Widget build(BuildContext context) {
    double totalSaved = 0;
    double totalTarget = 0;
    for (var g in _goals) {
      totalSaved += g.currentAmount;
      totalTarget += g.targetAmount;
    }

    final double overallProgress = totalTarget > 0 ? (totalSaved / totalTarget).clamp(0.0, 1.0) : 0.0;

    return PastelBackground(
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 16,
        title: Row(
          children: [
            GestureDetector(
              onTap: widget.onHomeTap,
              child: const ShibaMascot(pose: ShibaPose.avatar, size: 34),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                AppStrings.t('pots.title'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                ),
              ),
            ),
          ],
        ),
        actions: [
          NotificationBellButton(onNavigateTab: widget.onNavigateTab),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: GestureDetector(
              onTap: widget.onProfileTap,
              child: const StickerIcon('nav_profile', size: 26),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            )
          : RefreshIndicator(
              onRefresh: loadData,
              color: AppColors.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Total Savings Card
                      _buildTotalSavingsCard(
                        totalSaved: totalSaved,
                        totalTarget: totalTarget,
                        overallProgress: overallProgress,
                      ),
                      const SizedBox(height: 14),

                      // Round-Ups Toggle Card
                      _buildRoundUpsCard(),
                      const SizedBox(height: 18),

                      // Your Savings Pots Header
                      _buildPotsHeader(totalTarget: totalTarget),
                      const SizedBox(height: 12),

                      // Dynamic Grid of Pots or Empty State
                      if (_goals.isEmpty)
                        _buildEmptyPotsState()
                      else
                        _buildPotsGrid(),

                      if (_goals.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _buildShibaNote(),
                      ],

                      // Bottom padding for floating navigation bar
                      const SizedBox(height: 90),
                    ],
                  ),
                ),
              ),
            ),
      ),
    );
  }

  Widget _buildTotalSavingsCard({
    required double totalSaved,
    required double totalTarget,
    required double overallProgress,
  }) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Title + Pots Count badge + New Pot Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    AppStrings.t('pots.total_savings'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: AppColors.peachText,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.accentSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      AppStrings.t('pots.n_pots', args: {'n': '${_goals.length}'}),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.accentOnSoft,
                      ),
                    ),
                  ),
                ],
              ),

              // Interactive New Pot Button
              InkWell(
                onTap: _showCreatePotModal,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.35),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.add_rounded,
                        size: 16,
                        color: AppColors.accentText,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        AppStrings.t('pots.new'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.accentText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Main Amount
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                AppFormatters.isIdr
                    ? AppFormatters.formatCurrency(totalSaved)
                    : _formatCompact(totalSaved),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                  letterSpacing: -0.5,
                ),
              ),
              if (!AppFormatters.isIdr)
                Text(
                  '.${(totalSaved % 1 * 100).toInt().toString().padLeft(2, '0')}',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              const SizedBox(width: 10),
              if (totalTarget > 0)
                Text(
                  AppStrings.t('pots.of_goal', args: {'pct': (overallProgress * 100).toStringAsFixed(0)}),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Overall Target Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: overallProgress,
              minHeight: 7,
              backgroundColor: AppColors.trackSurface,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent),
            ),
          ),
          const SizedBox(height: 8),

          // Target Info Text
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${AppStrings.t('pots.target')}: ${AppFormatters.formatCurrency(totalTarget)}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              Text(
                totalTarget > totalSaved
                    ? AppStrings.t('pots.needed', args: {'amount': AppFormatters.formatCurrency(totalTarget - totalSaved)})
                    : AppStrings.t('pots.all_funded'),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: totalTarget > totalSaved ? AppColors.peachText : AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoundUpsCard() {
    return GlassCard(
      blur: false,
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          // Refresh Icon
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.sync_rounded,
              color: AppColors.peachText,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),

          // Titles
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t('pots.roundup_title'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppStrings.t('pots.roundup_body'),
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.peachText,
                  ),
                ),
              ],
            ),
          ),

          // Switch / Checkmark Toggle
          GestureDetector(
            onTap: () {
              setState(() {
                _isRoundUpsEnabled = !_isRoundUpsEnabled;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 48,
              height: 28,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: _isRoundUpsEnabled ? AppColors.accent : AppColors.borderStrong,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Align(
                alignment: _isRoundUpsEnabled ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: _isRoundUpsEnabled
                      ? Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: AppColors.accentText,
                        )
                      : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPotsHeader({required double totalTarget}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: '${AppStrings.t('pots.your_pots')} ',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              TextSpan(
                text: '(${_goals.length})',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.peachText,
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            Icon(
              Icons.flag_outlined,
              size: 14,
              color: AppColors.peachText,
            ),
            const SizedBox(width: 4),
            Text(
              '${AppStrings.t('pots.target')}: ${_formatCompact(totalTarget)}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.peachText,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEmptyPotsState() {
    return GlassCard(
      radius: 24,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ReactiveShiba(pose: ShibaPose.sleepy, size: 130),
            const SizedBox(height: 10),
            Text(
              AppStrings.t('pots.empty_title'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppStrings.t('pots.empty_body'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _showCreatePotModal,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.accentText,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(
                AppStrings.t('pots.create_first'),
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPotsGrid() {
    // Bangun Grid 2 kolom berpasangan
    final List<Widget> rows = [];
    for (int i = 0; i < _goals.length; i += 2) {
      final goal1 = _goals[i];
      final goal2 = (i + 1 < _goals.length) ? _goals[i + 1] : null;

      rows.add(
        Row(
          children: [
            Expanded(
              child: _buildPotCard(goal: goal1),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: goal2 != null ? _buildPotCard(goal: goal2) : const SizedBox(),
            ),
          ],
        ),
      );
      if (i + 2 < _goals.length) {
        rows.add(const SizedBox(height: 12));
      }
    }

    return Column(children: rows);
  }

  static const List<Color> _jarColors = [
    Color(0xFFFFB27A), // aprikot
    Color(0xFFF58FA8), // pink
    Color(0xFFF1CE63), // mentega
    Color(0xFF8CC7A1), // sage
    Color(0xFF8DB8E0), // langit
    Color(0xFFB99AE0), // lavender
  ];

  Color _jarColor(SavingsGoalModel goal) {
    final key = goal.id ?? goal.title.hashCode;
    return _jarColors[key.abs() % _jarColors.length];
  }

  Widget _buildPotCard({required SavingsGoalModel goal}) {
    final bool isCompleted = goal.isCompleted;
    final double percent = goal.progressPercent;
    final remaining = goal.remainingAmount;

    String targetDateText = AppStrings.t('pots.no_date');
    if (goal.targetDate != null) {
      targetDateText = DateFormat('MMM yyyy').format(goal.targetDate!);
    }

    return GlassCard(
      blur: false,
      radius: 24,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      onTap: () => _showPotActionsModal(goal),
      child: Column(
        children: [
          PotJar(
            key: ValueKey('jar-${goal.id ?? goal.title}'),
            progress: goal.progress,
            liquid: _jarColor(goal),
            size: 92,
            child: Text(goal.emoji, style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(height: 8),
          Text(
            goal.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  AppFormatters.formatCompact(goal.currentAmount),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(width: 3),
                Text(
                  '/ ${AppFormatters.formatCompact(goal.targetAmount)}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isCompleted
                      ? AppColors.income.withValues(alpha: 0.16)
                      : AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  isCompleted
                      ? AppStrings.t('pots.reached')
                      : '${percent.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: isCompleted ? AppColors.income : AppColors.accentOnSoft,
                  ),
                ),
              ),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Text(
                    isCompleted
                        ? ''
                        : AppStrings.t('pots.left',
                            args: {'amount': AppFormatters.formatCompact(remaining)}),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (!isCompleted) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                targetDateText,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.peachText,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Kartu shiba duduk di bawah daftar pot: senang bila ada target yang tercapai.
  Widget _buildShibaNote() {
    final done = _goals.where((g) => g.isCompleted).length;
    final almost = _goals
        .where((g) => !g.isCompleted && g.progress >= 0.8)
        .toList()
      ..sort((a, b) => b.progress.compareTo(a.progress));
    return GlassCard(
      radius: 24,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          ReactiveShiba(
            pose: done > 0 ? ShibaPose.celebrate : ShibaPose.sit,
            size: 72,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              done > 0
                  ? AppStrings.t('pots.note_done', args: {'n': '$done'})
                  : almost.isNotEmpty
                      ? AppStrings.t('pots.note_almost', args: {
                          'name': almost.first.title,
                          'pct': almost.first.progressPercent.toStringAsFixed(0),
                        })
                      : AppStrings.t('pots.note_keep'),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                height: 1.35,
                color: AppColors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Dialog / Modal Action saat Pot ditekan (Top-up, Detail, Hapus)
  void _showPotActionsModal(SavingsGoalModel goal) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (bottomSheetContext) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag Handle
              Container(
                width: 42,
                height: 4.5,
                decoration: BoxDecoration(
                  color: const Color(0xFFDCC8BB),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 18),

              // Header Pot Info
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.mintSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      goal.emoji,
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goal.title,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${AppFormatters.formatCurrency(goal.currentAmount)} / ${AppFormatters.formatCurrency(goal.targetAmount)} (${goal.progressPercent.toStringAsFixed(1)}%)',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Quick Action Buttons
              Row(
                children: [
                  // Top Up Button
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () {
                        Navigator.pop(bottomSheetContext);
                        _showTopUpDialog(goal);
                      },
                      icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                      label: Text(
                        AppStrings.pick('Top-up', 'Top up'),
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Edit Button
                  IconButton.filledTonal(
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.mintSoft,
                      foregroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.all(13),
                    ),
                    onPressed: () {
                      Navigator.pop(bottomSheetContext);
                      _showCreateOrEditPotModal(existingGoal: goal);
                    },
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    tooltip: AppStrings.pick('Ubah Pot', 'Edit pot'),
                  ),
                  const SizedBox(width: 8),

                  // Delete Button
                  IconButton.filledTonal(
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.peachSoft,
                      foregroundColor: AppColors.expense,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.all(13),
                    ),
                    onPressed: () {
                      Navigator.pop(bottomSheetContext);
                      _confirmDeletePot(goal);
                    },
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    tooltip: AppStrings.pick('Hapus Pot', 'Delete pot'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  /// Dialog Input Top Up Dana ke Pot
  void _showTopUpDialog(SavingsGoalModel goal) {
    var accountId = _accounts.isEmpty ? null : _accounts.first.id;
    final controller = TextEditingController();
    final quickAmounts = AppFormatters.isIdr
        ? [10000.0, 50000.0, 100000.0, 250000.0]
        : [10.0, 50.0, 100.0, 250.0];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4.5,
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCC8BB),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Text(
                          AppStrings.pick('Top-up: ${goal.title}', 'Top up: ${goal.title}'),
                          style: TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(goal.emoji, style: const TextStyle(fontSize: 18)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppStrings.pick('Kurang ${AppFormatters.formatCurrency(goal.remainingAmount)} lagi', '${AppFormatters.formatCurrency(goal.remainingAmount)} to go'),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Quick Chips
                    Wrap(
                      spacing: 8,
                      children: quickAmounts.map((amt) {
                        return ActionChip(
                          label: Text(
                            '+${AppFormatters.formatCompact(amt)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              color: AppColors.primary,
                            ),
                          ),
                          backgroundColor: AppColors.mintSoft,
                          side: BorderSide(color: AppColors.mintSoftBorder),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          onPressed: () {
                            setModalState(() {
                              controller.text = amt.toStringAsFixed(0);
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),

                    // Custom Input Field
                    TextField(
                      controller: controller,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      autofocus: true,
                      decoration: InputDecoration(
                      prefixIcon: AppFormatters.isIdr
                          ? Center(
                              widthFactor: 1.0,
                              heightFactor: 1.0,
                              child: Padding(
                                padding: const EdgeInsets.only(left: 14, right: 6),
                                child: Text(
                                  'Rp',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            )
                          : Icon(Icons.attach_money_rounded, color: AppColors.primary),
                        hintText: '0.00',
                        filled: true,
                        fillColor: AppColors.cardSurfaceAlt,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: AppColors.borderStrong),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: AppColors.borderStrong),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: AppColors.primary, width: 1.5),
                        ),
                      ),
                    ),
                    if (_accounts.length > 1) ...[
                      const SizedBox(height: 14),
                      Text(
                        AppStrings.pick('Dari dompet', 'From wallet'),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final a in _accounts)
                            PillChoice(
                              label: '${a.emoji} ${a.name}',
                              selected: a.id == accountId,
                              onTap: () => setModalState(() => accountId = a.id),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 20),

                    // Confirm Top-up Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () async {
                          final amount = double.tryParse(controller.text.trim()) ?? 0.0;
                          if (amount <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(AppStrings.pick('Masukkan nominal yang valid', 'Enter a valid amount'))),
                            );
                            return;
                          }

                          final messenger = ScaffoldMessenger.of(context);
                          var justCompleted = false;
                          if (goal.id != null) {
                            await DbHelper.instance.topUpSavingsGoalAndRecord(
                              goal.id!,
                              amount,
                              accountId: accountId,
                            );
                            await loadData();
                            // Pot yang baru saja penuh: rayakan dengan konfeti.
                            justCompleted = !goal.isCompleted &&
                                _goals.any((g) => g.id == goal.id && g.isCompleted);
                          }
                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                          }
                          if (mounted && justCompleted) {
                            Haptics.success();
                            // `context` di sini milik dialog yang sudah ditutup: pakai context State.
                            ConfettiBurst.show(this.context);
                          }
                          if (mounted) {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(AppStrings.pick('${AppFormatters.formatCurrency(amount)} masuk ke ${goal.title}', '${AppFormatters.formatCurrency(amount)} added to ${goal.title}')),
                                backgroundColor: AppColors.primary,
                              ),
                            );
                          }
                        },
                        child: Text(
                          AppStrings.pick('Tambah ke Pot', 'Add money'),
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Konfirmasi Hapus Pot
  void _confirmDeletePot(SavingsGoalModel goal) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.background,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            AppStrings.pick('Hapus ${goal.title}?', 'Delete ${goal.title}?'),
            style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.onSurface),
          ),
          content: Text(
            AppStrings.pick('Pot "${goal.title}" akan dihapus. Ini tidak bisa dibatalkan.', 'The pot "${goal.title}" will be deleted. This cannot be undone.'),
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(AppStrings.pick('Batal', 'Cancel'), style: TextStyle(color: AppColors.textMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.expense,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                Navigator.pop(dialogContext);
                if (goal.id != null) {
                  await DbHelper.instance.deleteSavingsGoal(goal.id!);
                  await loadData();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(AppStrings.pick('Pot "${goal.title}" dihapus', 'Pot "${goal.title}" deleted'))),
                    );
                  }
                }
              },
              child: Text(AppStrings.pick('Hapus', 'Delete'), style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        );
      },
    );
  }

  /// Modal Pembuatan Pot Tabungan Baru (New Pot)
  void _showCreatePotModal() {
    _showCreateOrEditPotModal();
  }

  /// Modal Pembuatan atau Edit Pot Tabungan
  void _showCreateOrEditPotModal({SavingsGoalModel? existingGoal}) {
    final isEditing = existingGoal != null;
    final titleController = TextEditingController(text: existingGoal?.title ?? '');
    final targetController = TextEditingController(
      text: existingGoal != null
          ? (AppFormatters.isIdr
              ? existingGoal.targetAmount.round().toString()
              : (existingGoal.targetAmount % 1 == 0
                  ? existingGoal.targetAmount.toInt().toString()
                  : existingGoal.targetAmount.toStringAsFixed(2)))
          : '',
    );
    final initialController = TextEditingController(
      text: existingGoal != null
          ? (AppFormatters.isIdr
              ? existingGoal.currentAmount.round().toString()
              : (existingGoal.currentAmount % 1 == 0
                  ? existingGoal.currentAmount.toInt().toString()
                  : existingGoal.currentAmount.toStringAsFixed(2)))
          : '',
    );
    DateTime? selectedDate = existingGoal?.targetDate;
    String selectedEmoji = existingGoal?.emoji ?? '🎯';

    final sampleEmojis = [
      '🎯', '🛡️', '🌸', '💻', '🎟️', '✈️', '🚗', '🏠', '🎓', '💍', '🎁', '💰', '👟', '🎮'
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (bottomSheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Drag Handle
                    Center(
                      child: Container(
                        width: 42,
                        height: 4.5,
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCC8BB),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isEditing ? AppStrings.pick('Ubah Pot', 'Edit pot') : AppStrings.pick('Pot Baru', 'New pot'),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close_rounded, color: AppColors.textMuted),
                          onPressed: () => Navigator.pop(bottomSheetContext),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Emoji Selector
                    Text(
                      AppStrings.pick('PILIH EMOJI', 'PICK AN EMOJI'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 44,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: sampleEmojis.length,
                        separatorBuilder: (context, index) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final emoji = sampleEmojis[index];
                          final isSelected = emoji == selectedEmoji;
                          return InkWell(
                            onTap: () {
                              setModalState(() {
                                selectedEmoji = emoji;
                              });
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.mintSoft : AppColors.cardSurfaceAlt,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected ? AppColors.primary : AppColors.borderStrong,
                                  width: isSelected ? 1.8 : 1,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                emoji,
                                style: const TextStyle(fontSize: 20),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Title Input
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        labelText: AppStrings.pick('Nama pot', 'Pot name'),
                        hintText: AppStrings.pick('mis. Liburan ke Bali, laptop baru', 'e.g. Bali trip, new laptop'),
                        filled: true,
                        fillColor: AppColors.cardSurfaceAlt,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: AppColors.borderStrong),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: AppColors.borderStrong),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: AppColors.primary, width: 1.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Target Amount & Initial Amount Row
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: targetController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: AppFormatters.isIdr ? AppStrings.pick('Target (Rp)', 'Target (Rp)') : AppStrings.pick('Target (\$)', 'Target (\$)'),
                              hintText: AppFormatters.isIdr ? '1000000' : '500.00',
                              filled: true,
                              fillColor: AppColors.cardSurfaceAlt,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(color: AppColors.borderStrong),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(color: AppColors.borderStrong),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(color: AppColors.primary, width: 1.5),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: initialController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: isEditing
                                  ? (AppFormatters.isIdr ? AppStrings.pick('Terkumpul (Rp)', 'Saved so far (Rp)') : AppStrings.pick('Terkumpul (\$)', 'Saved so far (\$)'))
                                  : (AppFormatters.isIdr ? AppStrings.pick('Saldo awal (Rp)', 'Starting amount (Rp)') : AppStrings.pick('Saldo awal (\$)', 'Starting amount (\$)')),
                              hintText: AppFormatters.isIdr ? '0' : '0.00',
                              filled: true,
                              fillColor: AppColors.cardSurfaceAlt,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(color: AppColors.borderStrong),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(color: AppColors.borderStrong),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(color: AppColors.primary, width: 1.5),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Target Date Picker Button
                    InkWell(
                      onTap: () async {
                        final now = DateTime.now();
                        final firstDate = (selectedDate != null && selectedDate!.isBefore(now))
                            ? selectedDate!
                            : now.subtract(const Duration(days: 365));
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate ?? now.add(const Duration(days: 90)),
                          firstDate: firstDate,
                          lastDate: DateTime(now.year + 10),
                        );
                        if (picked != null) {
                          setModalState(() {
                            selectedDate = picked;
                          });
                        }
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.cardSurfaceAlt,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.borderStrong),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.event_outlined, size: 18, color: AppColors.primary),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                selectedDate != null
                                    ? '${AppStrings.pick('Target', 'Due')}: ${DateFormat('d MMMM yyyy').format(selectedDate!)}'
                                    : AppStrings.pick('Tanggal target (opsional)', 'Target date (optional)'),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: selectedDate != null ? AppColors.onSurface : AppColors.textMuted,
                                  fontWeight: selectedDate != null ? FontWeight.w600 : FontWeight.w400,
                                ),
                              ),
                            ),
                            if (selectedDate != null)
                              IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 16),
                                onPressed: () {
                                  setModalState(() {
                                    selectedDate = null;
                                  });
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () async {
                          final title = titleController.text.trim();
                          final target = double.tryParse(targetController.text.trim()) ?? 0.0;
                          final initial = double.tryParse(initialController.text.trim()) ?? 0.0;

                          if (title.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(AppStrings.pick('Isi nama potnya dulu', 'Enter a name'))),
                            );
                            return;
                          }

                          if (target <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(AppStrings.pick('Target harus lebih besar dari 0', 'The target must be more than 0'))),
                            );
                            return;
                          }

                          final messenger = ScaffoldMessenger.of(context);

                          if (isEditing) {
                            // Konstruktor langsung (bukan copyWith) agar tanggal target
                            // bisa dikosongkan (null) oleh pengguna.
                            final updatedGoal = SavingsGoalModel(
                              id: existingGoal.id,
                              title: title,
                              targetAmount: target,
                              currentAmount: initial,
                              emoji: selectedEmoji,
                              targetDate: selectedDate,
                            );
                            await DbHelper.instance.updateSavingsGoal(updatedGoal);
                            await loadData();

                            if (bottomSheetContext.mounted) {
                              Navigator.pop(bottomSheetContext);
                            }

                            if (mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(AppStrings.pick('Pot "$title" diperbarui', 'Pot "$title" updated')),
                                  backgroundColor: AppColors.primary,
                                ),
                              );
                            }
                          } else {
                            final newGoal = SavingsGoalModel(
                              title: title,
                              targetAmount: target,
                              currentAmount: initial,
                              emoji: selectedEmoji,
                              targetDate: selectedDate,
                            );

                            await DbHelper.instance.insertSavingsGoal(newGoal);
                            await loadData();

                            if (bottomSheetContext.mounted) {
                              Navigator.pop(bottomSheetContext);
                            }

                            if (mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(AppStrings.pick('Pot "$title" dibuat', 'Pot "$title" created')),
                                  backgroundColor: AppColors.primary,
                                ),
                              );
                            }
                          }
                        },
                        child: Text(
                          isEditing ? AppStrings.pick('Simpan Perubahan', 'Save changes') : AppStrings.pick('Buat Pot', 'Create pot'),
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
