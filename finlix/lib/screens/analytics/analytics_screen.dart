import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/data/default_categories.dart';
import '../../core/database/db_helper.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/amount_input.dart';
import '../../core/utils/budget_period.dart';
import '../../core/utils/formatters.dart';
import '../../models/transaction_model.dart';
import '../../core/l10n/app_strings.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/pastel_background.dart';
import '../../widgets/shiba_mascot.dart';
import '../../widgets/reactive_shiba.dart';
import '../../widgets/sticker_icon.dart';
import '../../core/logic/period_recap.dart';
import '../../core/logic/shiba_mood.dart';
import '../../widgets/spending_calendar.dart';
import 'period_recap_screen.dart';
import '../../widgets/notification_bell_button.dart';
import '../../widgets/shiba_refresh.dart';
import '../../core/services/notification_service.dart';

/// Warna tiap kategori untuk donut, bar, dan daftar (dibuat berbeda satu sama lain).
Color _catColor(String id) {
  switch (id) {
    case 'cat_food':
      return const Color(0xFFE8935A);
    case 'cat_coffee':
      return const Color(0xFFB07A4F);
    case 'cat_groceries':
      return const Color(0xFF8DB27A);
    case 'cat_transport':
      return const Color(0xFF6FA8C9);
    case 'cat_bills':
      return const Color(0xFFE3B94F);
    case 'cat_shopping':
      return const Color(0xFFE88AA5);
    case 'cat_entertainment':
      return const Color(0xFFA58BD6);
    case 'cat_savings':
      return const Color(0xFFF2A98C);
    case 'cat_salary':
      return const Color(0xFF5FB88A);
    case 'cat_freelance':
      return const Color(0xFF62B5B0);
    case 'cat_investment':
      return const Color(0xFF7C94D6);
    case 'cat_gift':
      return const Color(0xFFD985C2);
    default:
      return DefaultCategories.byId(id)?.color ?? const Color(0xFFC98445);
  }
}

class AnalyticsScreen extends StatefulWidget {
  final VoidCallback? onHomeTap;
  final VoidCallback? onProfileTap;
  final void Function(int tabIndex)? onNavigateTab;

  const AnalyticsScreen({
    super.key,
    this.onHomeTap,
    this.onProfileTap,
    this.onNavigateTab,
  });

  @override
  State<AnalyticsScreen> createState() => AnalyticsScreenState();
}

class AnalyticsScreenState extends State<AnalyticsScreen> {
  DateTime? _selectedMonth;
  DateTime get selectedMonth => _selectedMonth ?? DateTime.now();

  List<TransactionModel> _allTransactions = [];
  bool _isLoading = true;
  double? _monthlyBudget;
  double get monthlyBudget =>
      _monthlyBudget ?? (AppFormatters.isIdr ? 5000000.0 : 1500.0);

  int _salaryDay = 25;
  bool _periodInitialized = false;

  /// Penanda periode berjalan saat data terakhir dimuat.
  DateTime? _lastAnchor;

  /// Penanda bulan untuk periode anggaran yang sedang berjalan.
  DateTime _currentAnchor() => BudgetPeriod.anchor(DateTime.now(), _salaryDay);

  BudgetPeriod get _period =>
      BudgetPeriod.forMonth(selectedMonth.year, selectedMonth.month, _salaryDay);

  int _selectedChartTab = 0; // 0 = Donut Chart, 1 = Weekly Bar Chart
  int _touchedPieIndex = -1;
  int _touchedBarIndex = -1;

  @override
  void initState() {
    super.initState();
    _selectedMonth = DateTime.now();
    loadData();
  }

  /// Memuat semua transaksi dan batas budget dari SQLite
  Future<void> loadData() async {
    // Lingkaran pemuatan hanya di awal (`_isLoading` mulai true). Memuat ulang tidak boleh mengganti
    // isi layar, supaya animasi shiba di `ShibaRefresh` tidak terputus.
    try {
      final data = await DbHelper.instance.getAllTransactions();
      final budget = await DbHelper.instance.getMonthlyBudget();
      final salary = await DbHelper.instance.getSalaryDay();
      NotificationService.instance.refreshUnreadCount();
      if (mounted) {
        setState(() {
          _allTransactions = data;
          _monthlyBudget = budget;
          if (!_periodInitialized || salary != _salaryDay) {
            _salaryDay = salary;
            _periodInitialized = true;
            _selectedMonth = _currentAnchor();
          } else {
            _selectedMonth = BudgetPeriod.follow(
              shown: selectedMonth,
              previous: _lastAnchor,
              current: _currentAnchor(),
            );
          }
          _lastAnchor = _currentAnchor();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showEditBudgetModal() {
    final controller = TextEditingController(text: AmountInput.initial(monthlyBudget));
    String? error;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return SafeArea(
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.85,
                ),
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 20,
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD8C7BA),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.pick('Budget Bulanan', 'Monthly budget'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded, size: 20),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.cardSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppStrings.pick('Tentukan batas belanja tiap bulan.', 'Set how much you want to spend at most each month.'),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textMuted,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: (AppFormatters.isIdr
                            ? [500000.0, 1000000.0, 2000000.0, 5000000.0, 10000000.0]
                            : [500.0, 1000.0, 1500.0, 2000.0, 3000.0])
                        .map((amt) {
                      final isSelected = AmountInput.parse(controller.text) == amt;
                      return ChoiceChip(
                        label: Text(AppFormatters.formatCompact(amt)),
                        selected: isSelected,
                        selectedColor: AppColors.mintAccentBg,
                        backgroundColor: AppColors.cardSurface,
                        labelStyle: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? AppColors.primary : AppColors.onSurface,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: isSelected ? AppColors.primary : AppColors.borderStrong,
                          ),
                        ),
                        onSelected: (selected) {
                          if (selected) {
                            setModalState(() {
                              controller.text = AmountInput.initial(amt);
                              error = null;
                            });
                          }
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: controller,
                    keyboardType: AmountInput.keyboard,
                    inputFormatters: AmountInput.formatters,
                      decoration: InputDecoration(
                      errorText: error,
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
                      labelText: AppStrings.pick('Nominal budget', 'Budget amount'),
                      filled: true,
                      fillColor: AppColors.cardSurface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: AppColors.borderSubtle),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: AppColors.primary, width: 1.6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () async {
                        final parsed = AmountInput.parse(controller.text);
                        if (parsed == null || parsed <= 0) {
                          setModalState(() => error = AppStrings.t('add.invalid_amount'));
                        } else {
                          final messenger = ScaffoldMessenger.of(context);
                          await DbHelper.instance.setMonthlyBudget(parsed);
                          await loadData();
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(AppStrings.pick('Budget bulanan diubah ke ${AppFormatters.formatCurrency(parsed)}', 'Monthly budget changed to ${AppFormatters.formatCurrency(parsed)}')),
                                backgroundColor: AppColors.primary,
                              ),
                            );
                          }
                        }
                      },
                      child: Text(
                        AppStrings.pick('Simpan Budget', 'Save budget'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
          },
        );
      },
    );
  }

  /// Pindah ke bulan sebelumnya
  void _prevMonth() {
    final cur = selectedMonth;
    setState(() {
      _selectedMonth = DateTime(cur.year, cur.month - 1);
      _touchedPieIndex = -1;
      _touchedBarIndex = -1;
    });
  }

  /// Pindah ke bulan berikutnya
  void _nextMonth() {
    final cur = selectedMonth;
    setState(() {
      _selectedMonth = DateTime(cur.year, cur.month + 1);
      _touchedPieIndex = -1;
      _touchedBarIndex = -1;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Filter transaksi berdasarkan bulan & tahun yang dipilih
    final period = _period;
    final monthlyTransactions =
        _allTransactions.where((tx) => period.contains(tx.date)).toList();

    // Hitung total pengeluaran & pemasukan bulan ini
    double totalExpense = 0;
    double totalIncome = 0;
    final List<TransactionModel> expenseTransactions = [];

    for (var tx in monthlyTransactions) {
      if (tx.type == TransactionType.expense) {
        totalExpense += tx.amount;
        expenseTransactions.add(tx);
      } else {
        totalIncome += tx.amount;
      }
    }

    final hasExpenses = totalExpense > 0;

    // Hitung pengeluaran per kategori
    final Map<String, double> categoryTotals = {};
    final Map<String, int> categoryCounts = {};
    for (var tx in expenseTransactions) {
      categoryTotals[tx.categoryId] = (categoryTotals[tx.categoryId] ?? 0) + tx.amount;
      categoryCounts[tx.categoryId] = (categoryCounts[tx.categoryId] ?? 0) + 1;
    }

    // Urutkan kategori berdasarkan total pengeluaran terbesar
    final sortedCategoryEntries = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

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
                AppStrings.t('analytics.title'),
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
          : ShibaRefresh(
              onRefresh: loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Date Month Selector Card
                      _buildMonthSelectorCard(),
                      const SizedBox(height: 14),

                      // Total Spent Summary Card dengan Segmented Category Progress Bar
                      _buildTotalSpentCard(
                        totalExpense: totalExpense,
                        totalIncome: totalIncome,
                        sortedCategories: sortedCategoryEntries,
                      ),
                      const SizedBox(height: 18),

                      if (!hasExpenses)
                        _buildEmptyExpenseState()
                      else ...[
                        // Step 2.3: Visualisasi Donut/Pie Chart & Weekly Bar Chart (fl_chart)
                        _buildChartCard(
                          totalExpense: totalExpense,
                          sortedCategories: sortedCategoryEntries,
                          expenseTransactions: expenseTransactions,
                        ),
                        const SizedBox(height: 14),
                        SpendingCalendar(
                          period: period,
                          daily: PeriodRecap.expensesByDay(_allTransactions, period),
                        ),
                        const SizedBox(height: 14),
                        _buildRecapButton(period),
                        const SizedBox(height: 18),

                        // Category Breakdown Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              AppStrings.t('analytics.breakdown'),
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.accentSoft,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                AppStrings.t('analytics.n_cat', args: {'n': '${sortedCategoryEntries.length}'}),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.accentOnSoft,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Daftar Kartu Kategori Riil dari Database
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: sortedCategoryEntries.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final entry = sortedCategoryEntries[index];
                            final cat = DefaultCategories.byId(entry.key);
                            final spent = entry.value;
                            final count = categoryCounts[entry.key] ?? 1;
                            final percentage = totalExpense > 0 ? (spent / totalExpense) * 100 : 0.0;

                            final name = AppStrings.category(entry.key, fallback: cat?.name ?? AppStrings.t('common.other'));

                            return _buildCategoryCard(
                              categoryId: entry.key,
                              title: name,
                              subtitle: '${AppStrings.t('analytics.n_tx', args: {'n': '$count'})} • ${percentage.toStringAsFixed(1)}%',
                              spent: AppFormatters.formatCurrency(spent),
                              total: AppFormatters.formatCurrency(totalExpense),
                              progress: totalExpense > 0 ? (spent / totalExpense) : 0.0,
                              progressColor: _catColor(entry.key),
                            );
                          },
                        ),
                        const SizedBox(height: 14),

                        // Dynamic Smart Insight Card
                        _buildSmartInsightCard(
                          totalExpense: totalExpense,
                          totalIncome: totalIncome,
                          topCategoryEntry: sortedCategoryEntries.isNotEmpty ? sortedCategoryEntries.first : null,
                        ),
                      ],

                      // Space for bottom nav bar
                      const SizedBox(height: 90),
                    ],
                  ),
                ),
              ),
            ),
      ),
    );
  }

  /// Pintu ke rekap periode ini.
  Widget _buildRecapButton(BudgetPeriod period) {
    return GlassCard(
      blur: false,
      radius: 24,
      padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
      onTap: () {
        final previous = BudgetPeriod.forMonth(
          selectedMonth.year,
          selectedMonth.month - 1,
          _salaryDay,
        );
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PeriodRecapScreen(
              recap: PeriodRecap.compute(_allTransactions, period, previous),
              period: period,
            ),
          ),
        );
      },
      child: Row(
        children: [
          const ReactiveShiba(pose: ShibaPose.celebrate, size: 58),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t('recap.title'),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
                Text(
                  AppStrings.t('recap.open'),
                  style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }

  /// Kartu Visualisasi Grafik Interaktif (Donut Share & Weekly Bar Chart)
  Widget _buildChartCard({
    required double totalExpense,
    required List<MapEntry<String, double>> sortedCategories,
    required List<TransactionModel> expenseTransactions,
  }) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Judul & Switch Tab Grafik
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: _capsLabel(AppStrings.t('analytics.spending_breakdown'))),
              const SizedBox(width: 8),
              // Segmented Toggle Pill (Donut / Bar)
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.chipSurface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildChartToggleTab(
                      index: 0,
                      icon: Icons.donut_large_rounded,
                      label: AppStrings.t('analytics.donut'),
                    ),
                    const SizedBox(width: 3),
                    _buildChartToggleTab(
                      index: 1,
                      icon: Icons.bar_chart_rounded,
                      label: AppStrings.t('analytics.weekly_tab'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Tampilan Grafik Sesuai Tab Terpilih
          if (_selectedChartTab == 0)
            _buildDonutChartSection(
              totalExpense: totalExpense,
              sortedCategories: sortedCategories,
            )
          else
            _buildWeeklyBarChartSection(
              expenseTransactions: expenseTransactions,
              totalExpense: totalExpense,
            ),
        ],
      ),
    );
  }

  /// Label kecil huruf besar yang mengecil bila tempatnya sempit.
  Widget _capsLabel(String text) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: AppColors.onSurfaceVariant,
          ),
        ),
      );

  Widget _buildChartToggleTab({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final bool isSelected = _selectedChartTab == index;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedChartTab = index;
          _touchedPieIndex = -1;
          _touchedBarIndex = -1;
        });
      },
      borderRadius: BorderRadius.circular(11),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? AppColors.accentText : AppColors.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? AppColors.accentText : AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDonutChartSection({
    required double totalExpense,
    required List<MapEntry<String, double>> sortedCategories,
  }) {
    MapEntry<String, double>? activeEntry;
    if (_touchedPieIndex >= 0 && _touchedPieIndex < sortedCategories.length) {
      activeEntry = sortedCategories[_touchedPieIndex];
    }

    final activeCat = activeEntry != null ? DefaultCategories.byId(activeEntry.key) : null;
    final activeSpent = activeEntry?.value ?? totalExpense;
    final activePercentage = totalExpense > 0 ? (activeSpent / totalExpense) * 100 : 0.0;
    final activeTitle = activeEntry != null
        ? AppStrings.category(activeEntry.key, fallback: activeCat?.name ?? AppStrings.t('common.other'))
        : AppStrings.t('analytics.total_out');

    return Column(
      children: [
        SizedBox(
          height: 205,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  pieTouchData: PieTouchData(
                    touchCallback: (FlTouchEvent event, pieTouchResponse) {
                      setState(() {
                        if (!event.isInterestedForInteractions ||
                            pieTouchResponse == null ||
                            pieTouchResponse.touchedSection == null) {
                          _touchedPieIndex = -1;
                          return;
                        }
                        _touchedPieIndex =
                            pieTouchResponse.touchedSection!.touchedSectionIndex;
                      });
                    },
                  ),
                  borderData: FlBorderData(show: false),
                  sectionsSpace: 3,
                  centerSpaceRadius: 52,
                  sections: sortedCategories.asMap().entries.map((item) {
                    final index = item.key;
                    final entry = item.value;
                    final color = _catColor(entry.key);
                    final double spent = entry.value;
                    final double percent = totalExpense > 0 ? (spent / totalExpense) * 100 : 0;
                    final isTouched = index == _touchedPieIndex;
                    final radius = isTouched ? 36.0 : 28.0;

                    return PieChartSectionData(
                      color: color,
                      value: spent,
                      title: '${percent.toStringAsFixed(0)}%',
                      radius: radius,
                      showTitle: percent >= 8,
                      titleStyle: TextStyle(
                        fontSize: isTouched ? 12.5 : 10.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        shadows: const [
                          Shadow(
                            color: Colors.black26,
                            blurRadius: 3,
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),

              // Konten Tengah Lubang Donut (Nama Kategori & Nominal), tidak boleh menimpa cincinnya.
              SizedBox(
                width: 92,
                child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    activeTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: activeEntry != null ? _catColor(activeEntry.key) : AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      AppFormatters.formatCurrency(activeSpent),
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  if (activeCat != null)
                    Text(
                      '${activePercentage.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _catColor(activeEntry!.key),
                      ),
                    ),
                ],
              ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Interactive Legend Wrap
        Wrap(
          spacing: 8,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: sortedCategories.asMap().entries.map((item) {
            final index = item.key;
            final entry = item.value;
            final cat = DefaultCategories.byId(entry.key);
            final color = _catColor(entry.key);
            final name = AppStrings.category(entry.key, fallback: cat?.name ?? AppStrings.t('common.other'));
            final percent = totalExpense > 0 ? (entry.value / totalExpense) * 100 : 0.0;
            final isSelected = index == _touchedPieIndex;

            return InkWell(
              onTap: () {
                setState(() {
                  _touchedPieIndex = isSelected ? -1 : index;
                });
              },
              borderRadius: BorderRadius.circular(10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isSelected ? color.withValues(alpha: 0.18) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? color : AppColors.borderStrong,
                    width: isSelected ? 1.4 : 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$name ${percent.toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? AppColors.onSurface : AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildWeeklyBarChartSection({
    required List<TransactionModel> expenseTransactions,
    required double totalExpense,
  }) {
    // Kelompokkan pengeluaran ke 5 rentang mingguan dalam sebulan
    // Minggu dihitung dari awal periode anggaran (bukan tanggal 1 kalender).
    final period = _period;
    final weeklyTotals = [0.0, 0.0, 0.0, 0.0, 0.0];
    for (var tx in expenseTransactions) {
      final txDay = DateTime(tx.date.year, tx.date.month, tx.date.day);
      final weekIndex = (txDay.difference(period.start).inDays ~/ 7).clamp(0, 4);
      weeklyTotals[weekIndex] += tx.amount;
    }

    double maxVal = 0;
    int peakWeekIndex = 0;
    for (int i = 0; i < weeklyTotals.length; i++) {
      if (weeklyTotals[i] > maxVal) {
        maxVal = weeklyTotals[i];
        peakWeekIndex = i;
      }
    }
    final maxY = maxVal > 0 ? maxVal * 1.25 : 100.0;
    // Bagi dengan jumlah minggu yang benar-benar ada di bulan terpilih
    // (Februari non-kabisat hanya punya 4 minggu penuh).
    final weeksInMonth = period.totalDays > 28 ? 5 : 4;
    final weeklyAvg = weeklyTotals.reduce((a, b) => a + b) / weeksInMonth;

    final weekLabels = List<String>.generate(5, (i) {
      final from = period.start.add(Duration(days: i * 7));
      if (i == 4) return 'W5\n${from.day}+';
      final toRaw = DateTime(from.year, from.month, from.day + 6);
      final to = toRaw.isAfter(period.lastDay) ? period.lastDay : toRaw;
      return 'W${i + 1}\n${from.day}-${to.day}';
    });

    return Column(
      children: [
        SizedBox(
          height: 180,
          child: BarChart(
            BarChartData(
              maxY: maxY,
              barTouchData: BarTouchData(
                enabled: true,
                touchCallback: (FlTouchEvent event, barTouchResponse) {
                  setState(() {
                    if (!event.isInterestedForInteractions ||
                        barTouchResponse == null ||
                        barTouchResponse.spot == null) {
                      _touchedBarIndex = -1;
                      return;
                    }
                    _touchedBarIndex = barTouchResponse.spot!.touchedBarGroupIndex;
                  });
                },
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (group) => const Color(0xFF2C3E35),
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final weekNum = group.x + 1;
                    return BarTooltipItem(
                      '${AppStrings.t('analytics.week')} $weekNum\n${AppFormatters.formatCurrency(rod.toY)}',
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    );
                  },
                ),
              ),
              titlesData: FlTitlesData(
                show: true,
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 34,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index < 0 || index >= weekLabels.length) {
                        return const SizedBox();
                      }
                      final isSelected = index == _touchedBarIndex || index == peakWeekIndex;
                      return Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Text(
                          weekLabels[index],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? AppColors.primary : AppColors.textMuted,
                            height: 1.15,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: maxY / 3,
                getDrawingHorizontalLine: (value) => const FlLine(
                  color: Color(0xFFEBDDD3),
                  strokeWidth: 1,
                  dashArray: [4, 4],
                ),
              ),
              barGroups: weeklyTotals.asMap().entries.map((item) {
                final index = item.key;
                final val = item.value;
                final isPeak = index == peakWeekIndex && val > 0;
                final isTouched = index == _touchedBarIndex;

                return BarChartGroupData(
                  x: index,
                  barRods: [
                    BarChartRodData(
                      toY: val,
                      color: isTouched
                          ? AppColors.primary
                          : isPeak
                              ? const Color(0xFFE08A4A)
                              : AppColors.accent,
                      width: 22,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                      backDrawRodData: BackgroundBarChartRodData(
                        show: true,
                        toY: maxY,
                        color: AppColors.trackSurface,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Ringkasan bawah: turun ke baris kedua bila tidak muat.
        SizedBox(
          width: double.infinity,
          child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.mintSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.trending_up_rounded, size: 14, color: AppColors.primary),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      maxVal > 0
                          ? '${AppStrings.t('analytics.peak')}: ${AppStrings.t('analytics.week')} ${peakWeekIndex + 1} (${AppFormatters.formatCurrency(maxVal)})'
                          : AppStrings.pick('Belum ada pengeluaran', 'No spending yet'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              AppStrings.pick('Rata-rata mingguan: ${AppFormatters.formatCurrency(weeklyAvg)}', 'Weekly avg: ${AppFormatters.formatCurrency(weeklyAvg)}'),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
          ),
        ),
      ],
    );
  }

  Widget _buildMonthSelectorCard() {
    final cur = selectedMonth;
    final monthLabel = _salaryDay == 1
        ? DateFormat('MMMM yyyy').format(cur)
        : _period.label();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.cardSurfaceAlt,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.borderSubtle,
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left Chevron Button
          InkWell(
            onTap: _prevMonth,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.borderStrong,
                  width: 1,
                ),
              ),
              child: Icon(
                Icons.chevron_left_rounded,
                color: AppColors.onSurface,
                size: 20,
              ),
            ),
          ),

          // Center Date (Clickable to open month picker modal)
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _showMonthPickerModal,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      color: AppColors.primary,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      monthLabel,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: AppColors.onSurface,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Right Chevron Button
          InkWell(
            onTap: _nextMonth,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.borderStrong,
                  width: 1,
                ),
              ),
              child: Icon(
                Icons.chevron_right_rounded,
                color: AppColors.onSurface,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Modal Pemilih Bulan & Tahun langsung di Analytics Screen
  void _showMonthPickerModal() {
    int pickerYear = selectedMonth.year;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (bottomSheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final months = [
              for (var i = 1; i <= 12; i++)
                {'name': DateFormat('MMM').format(DateTime(2024, i)), 'val': i},
            ];

            final currentNow = _currentAnchor();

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
                  const SizedBox(height: 16),

                  // Header Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.pick('Pilih Bulan', 'Choose a month'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          backgroundColor: AppColors.mintSoft,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          setState(() {
                            _selectedMonth = _currentAnchor();
                            _touchedPieIndex = -1;
                            _touchedBarIndex = -1;
                          });
                          Navigator.pop(bottomSheetContext);
                        },
                        icon: const Icon(Icons.today_rounded, size: 16),
                        label: Text(
                          AppStrings.pick('Bulan Ini', 'This month'),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Year Navigation Selector
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurfaceAlt,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.borderStrong,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: Icon(Icons.chevron_left_rounded, color: AppColors.onSurface),
                          onPressed: () {
                            setModalState(() {
                              pickerYear--;
                            });
                          },
                        ),
                        Text(
                          '$pickerYear',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.chevron_right_rounded, color: AppColors.onSurface),
                          onPressed: () {
                            setModalState(() {
                              pickerYear++;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Grid of 12 Months (4 columns x 3 rows)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.45,
                    ),
                    itemCount: 12,
                    itemBuilder: (context, index) {
                      final m = months[index];
                      final int monthVal = m['val'] as int;
                      final bool isSelected = selectedMonth.year == pickerYear &&
                          selectedMonth.month == monthVal;
                      final bool isCurrentMonth =
                          currentNow.year == pickerYear && currentNow.month == monthVal;

                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _selectedMonth = DateTime(pickerYear, monthVal, 1);
                              _touchedPieIndex = -1;
                              _touchedBarIndex = -1;
                            });
                            Navigator.pop(bottomSheetContext);
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary
                                  : isCurrentMonth
                                      ? AppColors.mintSoft
                                      : AppColors.cardSurfaceAlt,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : isCurrentMonth
                                        ? const Color(0xFF9BDBC1)
                                        : AppColors.borderStrong,
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  m['name'] as String,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: isSelected || isCurrentMonth
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: isSelected
                                        ? Colors.white
                                        : isCurrentMonth
                                            ? AppColors.primary
                                            : AppColors.onSurface,
                                  ),
                                ),
                                if (isCurrentMonth && !isSelected)
                                  Container(
                                    margin: const EdgeInsets.only(top: 2),
                                    width: 4,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTotalSpentCard({
    required double totalExpense,
    required double totalIncome,
    required List<MapEntry<String, double>> sortedCategories,
  }) {
    final double budget = monthlyBudget;
    final double remainingBudget = budget - totalExpense;
    final bool isOverBudget = budget > 0 && totalExpense > budget;
    final bool isNearLimit = !isOverBudget && budget > 0 && totalExpense >= (budget * 0.8);
    final double budgetPercent = budget > 0 ? ((totalExpense / budget) * 100) : 0.0;

    final Color statusBg = isOverBudget
        ? AppColors.peachSoft
        : (isNearLimit ? const Color(0xFFFEF3C7) : AppColors.mintAccentBg);
    final Color statusTextColor = isOverBudget
        ? AppColors.expense
        : (isNearLimit ? const Color(0xFFB45309) : AppColors.primary);
    final String statusLabel = isOverBudget
        ? AppStrings.pick('Lewat budget', 'Over budget')
        : (isNearLimit ? AppStrings.pick('Mendekati batas', 'Close to the limit') : AppStrings.pick('Aman', 'On track'));
    final IconData statusIcon = isOverBudget
        ? Icons.warning_amber_rounded
        : (isNearLimit ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Total Spent label + Status badge + Edit Budget button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: _capsLabel(AppStrings.t('analytics.total_month'))),
              const SizedBox(width: 8),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          statusIcon,
                          size: 13,
                          color: statusTextColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: statusTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: _showEditBudgetModal,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.peachAccentBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.peachAccentBorder,
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        Icons.edit_outlined,
                        size: 14,
                        color: AppColors.peachText,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Main Amount Display (mengecil bila angkanya panjang)
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                AppFormatters.formatCurrency(totalExpense),
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '/ ${AppFormatters.formatCurrency(budget)} budget',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          ),
          const SizedBox(height: 12),

          // Budget Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: budget > 0 ? (totalExpense / budget).clamp(0.0, 1.0) : 0.0,
              minHeight: 8,
              backgroundColor: AppColors.chipSurface,
              valueColor: AlwaysStoppedAnimation<Color>(
                isOverBudget
                    ? AppColors.expense
                    : (isNearLimit ? const Color(0xFFE28A3B) : AppColors.primary),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Dynamic Segmented Category Bar
          if (sortedCategories.isNotEmpty && totalExpense > 0) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                height: 6,
                color: AppColors.chipSurface,
                child: Row(
                  children: sortedCategories.map((entry) {
                    final color = _catColor(entry.key);
                    final flex = ((entry.value / totalExpense) * 1000).toInt().clamp(1, 1000);
                    return Expanded(
                      flex: flex,
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 0.5),
                        color: color,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],

          // Bottom Stats
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppStrings.pick('${budgetPercent.toStringAsFixed(1)}% budget terpakai', '${budgetPercent.toStringAsFixed(1)}% of budget used'),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              Text(
                remainingBudget >= 0
                    ? AppStrings.pick('Sisa ${AppFormatters.formatCurrency(remainingBudget)}', '${AppFormatters.formatCurrency(remainingBudget)} left')
                    : AppStrings.pick('Lewat ${AppFormatters.formatCurrency(remainingBudget.abs())}', '${AppFormatters.formatCurrency(remainingBudget.abs())} over budget'),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: remainingBudget >= 0 ? AppColors.primary : AppColors.expense,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyExpenseState() {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      radius: 24,
      child: SizedBox(
        width: double.infinity,
        child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ReactiveShiba(pose: ShibaPose.sleepy, size: 130),
          const SizedBox(height: 10),
          Text(
            AppStrings.t('analytics.empty_title'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.t('analytics.empty_body'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textMuted,
              height: 1.4,
            ),
          ),
        ],
        ),
      ),
    );
  }

  Widget _buildCategoryCard({
    required String categoryId,
    required String title,
    required String subtitle,
    required String spent,
    required String total,
    required double progress,
    required Color progressColor,
  }) {
    return GlassCard(
      blur: false,
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        children: [
          Row(
            children: [
              StickerIcon.category(categoryId, size: 42),
              const SizedBox(width: 12),

              // Title and Subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),

              // Spent / Total: totalnya turun ke baris kedua bila angkanya panjang.
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.42),
                child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  Text(
                    spent,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  Text(
                    ' / $total',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: AppColors.trackSurface,
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmartInsightCard({
    required double totalExpense,
    required double totalIncome,
    required MapEntry<String, double>? topCategoryEntry,
  }) {
    String insightTitle = AppStrings.t('analytics.insight_title');
    String badgeText = '';
    Color badgeColor = AppColors.primary;
    Color badgeBg = AppColors.mintAccentBg;
    String insightMessage = '';

    if (topCategoryEntry != null) {
      final cat = DefaultCategories.byId(topCategoryEntry.key);
      final catName = AppStrings.category(topCategoryEntry.key, fallback: cat?.name ?? AppStrings.t('common.other'));
      final double percentage = totalExpense > 0 ? (topCategoryEntry.value / totalExpense) * 100 : 0;

      badgeText = AppStrings.t('analytics.top_cat');
      badgeColor = AppColors.accentOnSoft;
      badgeBg = AppColors.accentSoft;

      insightMessage = AppStrings.t('analytics.insight_top', args: {
        'cat': catName,
        'amount': AppFormatters.formatCurrency(topCategoryEntry.value),
        'pct': percentage.toStringAsFixed(0),
      });
    } else {
      insightMessage = AppStrings.t('analytics.insight_none');
    }

    // Rekap mingguan: 7 hari terakhir vs 7 hari sebelumnya (selalu dihitung dari hari ini).
    final recap = WeeklyRecap.compute(_allTransactions, DateTime.now());
    final change = recap.changePct;
    String? recapText;
    var pose = ShibaPose.sit;
    if (change == null) {
      if (recap.thisWeek > 0) {
        recapText = AppStrings.t('analytics.recap_first',
            args: {'amount': AppFormatters.formatCurrency(recap.thisWeek)});
      }
    } else if (change <= -1) {
      recapText = AppStrings.t('analytics.recap_less',
          args: {'pct': change.abs().toStringAsFixed(0)});
      if (change <= -10) pose = ShibaPose.celebrate;
    } else if (change >= 1) {
      recapText = AppStrings.t('analytics.recap_more',
          args: {'pct': change.toStringAsFixed(0)});
    } else {
      recapText = AppStrings.t('analytics.recap_same');
    }

    return GlassCard(
      radius: 24,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ReactiveShiba(pose: pose, size: 72),
          const SizedBox(width: 12),

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      insightTitle,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    if (badgeText.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: badgeColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  insightMessage,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.onSurfaceVariant,
                    height: 1.3,
                  ),
                ),
                if (recapText != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    recapText,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                      color: change != null && change >= 1
                          ? AppColors.expense
                          : AppColors.onSurface,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
