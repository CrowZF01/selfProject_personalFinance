import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/data/default_categories.dart';
import '../../core/database/db_helper.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/budget_period.dart';
import '../../core/utils/formatters.dart';
import '../../models/transaction_model.dart';
import '../../widgets/notification_bell_button.dart';
import '../../core/services/notification_service.dart';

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

  /// Penanda bulan untuk periode anggaran yang sedang berjalan.
  DateTime _currentAnchor() {
    final p = BudgetPeriod.current(DateTime.now(), _salaryDay);
    return DateTime(p.start.year, p.start.month, 1);
  }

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
    setState(() => _isLoading = true);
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
          }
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
    final controller = TextEditingController(text: monthlyBudget.toStringAsFixed(0));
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
                        'Batas Anggaran Bulanan',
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
                    'Tetapkan target maksimal belanja bulanan untuk menjaga stabilitas dompet FinLix Anda.',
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
                      final isSelected = double.tryParse(controller.text) == amt;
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
                              controller.text = amt.toStringAsFixed(0);
                            });
                          }
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
                      labelText: 'Nominal Batas Anggaran',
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
                        backgroundColor: const Color(0xFF00583A),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () async {
                        final parsed = double.tryParse(controller.text);
                        if (parsed != null && parsed > 0) {
                          final messenger = ScaffoldMessenger.of(context);
                          await DbHelper.instance.setMonthlyBudget(parsed);
                          await loadData();
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text('Batas budget bulanan berhasil diubah ke ${AppFormatters.formatCurrency(parsed)}!'),
                                backgroundColor: AppColors.primary,
                              ),
                            );
                          }
                        }
                      },
                      child: const Text(
                        'Simpan Anggaran',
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 16,
        title: Row(
          children: [
            // App Logo Icon (Wallet -> Home)
            Tooltip(
              message: 'Home',
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: widget.onHomeTap,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.mintSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.mintSoftBorder,
                        width: 1,
                      ),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'FINLIX',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: AppColors.textMuted,
                  ),
                ),
                Text(
                  'Analytics',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          // Notification Bell Button
          NotificationBellButton(onNavigateTab: widget.onNavigateTab),
          const SizedBox(width: 8),

          // Profile Avatar (Tap -> Profile)
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Tooltip(
              message: 'Profile',
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: widget.onProfileTap,
                  child: CircleAvatar(
                    radius: 19,
                    backgroundColor: AppColors.mintAccentBg,
                    child: CircleAvatar(
                      radius: 17,
                      backgroundColor: AppColors.pastelOrange,
                      child: Icon(
                        Icons.person_rounded,
                        size: 22,
                        color: AppColors.peachText,
                      ),
                    ),
                  ),
                ),
              ),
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
                        const SizedBox(height: 18),

                        // Category Breakdown Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Category Breakdown',
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.mintSoft,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                '${sortedCategoryEntries.length} ${sortedCategoryEntries.length == 1 ? "Category" : "Categories"}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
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

                            final icon = cat?.icon ?? Icons.category_rounded;
                            final color = cat?.color ?? AppColors.primary;
                            final name = cat?.name ?? 'Other';

                            return _buildCategoryCard(
                              icon: icon,
                              iconBgColor: color.withValues(alpha: 0.16),
                              iconColor: color,
                              title: name,
                              subtitle: '$count ${count == 1 ? "transaction" : "transactions"} • ${percentage.toStringAsFixed(1)}%',
                              spent: AppFormatters.formatCurrency(spent),
                              total: AppFormatters.formatCurrency(totalExpense),
                              progress: totalExpense > 0 ? (spent / totalExpense) : 0.0,
                              progressColor: color,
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
    );
  }

  /// Kartu Visualisasi Grafik Interaktif (Donut Share & Weekly Bar Chart)
  Widget _buildChartCard({
    required double totalExpense,
    required List<MapEntry<String, double>> sortedCategories,
    required List<TransactionModel> expenseTransactions,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurfaceAlt,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.borderSubtle,
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Judul & Switch Tab Grafik
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SPENDING BREAKDOWN',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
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
                      label: 'Donut',
                    ),
                    const SizedBox(width: 3),
                    _buildChartToggleTab(
                      index: 1,
                      icon: Icons.bar_chart_rounded,
                      label: 'Weekly',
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
          color: isSelected ? AppColors.primary : Colors.transparent,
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
              color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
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
    final activeTitle = activeCat?.name ?? 'Total Spent';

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
                    final cat = DefaultCategories.byId(entry.key);
                    final color = cat?.color ?? AppColors.primary;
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

              // Konten Tengah Lubang Donut (Nama Kategori & Nominal)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    activeCat != null ? activeTitle : 'Total Spent',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: activeCat?.color ?? AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppFormatters.formatCurrency(activeSpent),
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurface,
                      letterSpacing: -0.3,
                    ),
                  ),
                  if (activeCat != null)
                    Text(
                      '${activePercentage.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: activeCat.color,
                      ),
                    ),
                ],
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
            final color = cat?.color ?? AppColors.primary;
            final name = cat?.name ?? 'Other';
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
                      'Week $weekNum\n${AppFormatters.formatCurrency(rod.toY)}',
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
                          ? const Color(0xFF00583A)
                          : isPeak
                              ? AppColors.primary
                              : const Color(0xFF81B29A),
                      width: 22,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                      backDrawRodData: BackgroundBarChartRodData(
                        show: true,
                        toY: maxY,
                        color: const Color(0xFFF3E7DC),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Bottom Stats Summary Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.mintSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(Icons.trending_up_rounded, size: 14, color: AppColors.primary),
                  const SizedBox(width: 4),
                  Text(
                    maxVal > 0
                        ? 'Peak: Week ${peakWeekIndex + 1} (${AppFormatters.formatCurrency(maxVal)})'
                        : 'No expenses yet',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              'Weekly Avg: ${AppFormatters.formatCurrency(weeklyAvg)}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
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
              {'name': 'Jan', 'val': 1},
              {'name': 'Feb', 'val': 2},
              {'name': 'Mar', 'val': 3},
              {'name': 'Apr', 'val': 4},
              {'name': 'May', 'val': 5},
              {'name': 'Jun', 'val': 6},
              {'name': 'Jul', 'val': 7},
              {'name': 'Aug', 'val': 8},
              {'name': 'Sep', 'val': 9},
              {'name': 'Oct', 'val': 10},
              {'name': 'Nov', 'val': 11},
              {'name': 'Dec', 'val': 12},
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
                        'Pilih Bulan Analitik',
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
                        label: const Text(
                          'Bulan Ini',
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
        ? 'Over Budget'
        : (isNearLimit ? 'Mendekati Batas (80%+)' : 'On Track');
    final IconData statusIcon = isOverBudget
        ? Icons.warning_amber_rounded
        : (isNearLimit ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurfaceAlt,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.borderSubtle,
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Total Spent label + Status badge + Edit Budget button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TOTAL SPENT THIS MONTH',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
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

          // Main Amount Display
          Row(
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
                    final cat = DefaultCategories.byId(entry.key);
                    final color = cat?.color ?? AppColors.primary;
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
                '${budgetPercent.toStringAsFixed(1)}% anggaran terpakai',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              Text(
                remainingBudget >= 0
                    ? '+${AppFormatters.formatCurrency(remainingBudget)} sisa budget'
                    : '-${AppFormatters.formatCurrency(remainingBudget.abs())} over budget',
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        color: AppColors.cardSurfaceAlt,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.borderSubtle,
          width: 1.2,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AppColors.mintSoft,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.mintSoftBorder, width: 1.5),
            ),
            child: Icon(
              Icons.query_stats_rounded,
              color: AppColors.primary,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No Expenses This Month',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Transactions you add with the (+) button will automatically appear here to visualize your spending trends.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textMuted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String spent,
    required String total,
    required double progress,
    required Color progressColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.borderSubtle,
          width: 1.2,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Category Icon
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 22,
                ),
              ),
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

              // Spent / Total
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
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
    String insightTitle = 'Smart Insight';
    String badgeText = 'Positive';
    Color badgeColor = AppColors.primary;
    Color badgeBg = AppColors.mintAccentBg;
    String insightMessage = '';

    if (topCategoryEntry != null) {
      final cat = DefaultCategories.byId(topCategoryEntry.key);
      final catName = cat?.name ?? 'Other';
      final double percentage = totalExpense > 0 ? (topCategoryEntry.value / totalExpense) * 100 : 0;

      badgeText = 'Top Category';
      badgeColor = const Color(0xFFD97706);
      badgeBg = const Color(0xFFFFEDD5);

      insightMessage =
          '$catName is your largest expense this month, accounting for ${AppFormatters.formatCurrency(topCategoryEntry.value)} (${percentage.toStringAsFixed(0)}% of total spent).';
    } else {
      insightMessage = 'You have no expenses recorded for this month yet.';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.borderSubtle,
          width: 1.2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Lightbulb Icon Container
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFFED7AA),
                width: 1,
              ),
            ),
            child: const Icon(
              Icons.lightbulb_rounded,
              color: Color(0xFFF59E0B),
              size: 22,
            ),
          ),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
