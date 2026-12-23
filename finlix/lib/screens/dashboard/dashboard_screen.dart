import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/data/default_categories.dart';
import '../../core/database/db_helper.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/budget_period.dart';
import '../../core/utils/formatters.dart';
import '../../models/category_model.dart';
import '../../models/transaction_model.dart';
import '../../widgets/animated_amount.dart';
import '../../widgets/fade_in_slide.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/pastel_background.dart';
import '../../widgets/shiba_card.dart';
import '../../widgets/shiba_mascot.dart';
import '../../widgets/shiba_refresh.dart';
import '../../widgets/receipt_field.dart' show ReceiptThumbnail;
import '../../widgets/sticker_icon.dart';
import '../../widgets/notification_bell_button.dart';
import '../../core/services/notification_service.dart';
import '../transactions/add_transaction_screen.dart';
import '../wallets/wallets_screen.dart';
import '../../models/account_model.dart';
import '../../core/logic/daily_allowance.dart';
import '../../core/logic/recurrence.dart';
import '../../core/logic/shiba_mood.dart';
import '../../models/recurring_model.dart';
import '../../widgets/safe_to_spend_card.dart';
import '../planning/budget_screen.dart';
import '../profile/shiba_profile_screen.dart';
import '../../widgets/reactive_shiba.dart';
import '../../core/utils/haptics.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback? onHomeTap;
  final VoidCallback? onProfileTap;
  final void Function(int tabIndex)? onNavigateTab;

  const DashboardScreen({
    super.key,
    this.onHomeTap,
    this.onProfileTap,
    this.onNavigateTab,
  });

  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen> {
  List<TransactionModel> _transactions = [];
  double _totalBalance = 0;
  int _accountCount = 1;
  Map<int, String> _accountNames = {};
  List<AccountModel> _accounts = [];
  double _budget = 0;
  List<RecurringModel> _recurring = [];
  Set<int> _receiptIds = {};

  /// Teks gelembung sementara setelah shiba diketuk (null = teks mood biasa).
  String? _tapBubble;
  Timer? _bubbleTimer;
  final _random = math.Random();
  Map<int, double> _accountBalances = {};

  /// Nama dompet untuk label transaksi; kosong bila hanya punya satu dompet.
  String? _walletLabel(TransactionModel tx) {
    if (_accountNames.length < 2) return null;
    return _accountNames[tx.accountId];
  }
  bool _isLoading = true;
  bool _hasLoaded = false;
  DateTime? _selectedDate;
  bool? _isDaySpecific;

  TextEditingController? _searchController;
  TextEditingController get _effectiveSearchController =>
      _searchController ??= TextEditingController();

  TransactionType? _selectedTypeFilter;
  String? _selectedCategoryId;
  bool? _searchAllPeriod;
  int _salaryDay = 25;
  bool _periodInitialized = false;

  /// Penanda periode berjalan saat data terakhir dimuat.
  DateTime? _lastAnchor;
  bool get _isSearchAllPeriod => _searchAllPeriod ?? false;

  DateTime get selectedDate => _selectedDate ?? DateTime.now();
  bool get isDaySpecific => _isDaySpecific ?? false;

  /// Penanda bulan untuk periode anggaran yang sedang berjalan.
  DateTime _currentAnchor() => BudgetPeriod.anchor(DateTime.now(), _salaryDay);

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _isDaySpecific = false;
    _searchController = TextEditingController();
    _searchAllPeriod = false;
    loadData();
  }

  @override
  void dispose() {
    _searchController?.dispose();
    _bubbleTimer?.cancel();
    super.dispose();
  }

  Future<void> loadData() async {
    // Spinner hanya pada pemuatan pertama; setelahnya angka berubah dengan animasi.
    if (!_hasLoaded) setState(() => _isLoading = true);
    try {
      final data = await DbHelper.instance.getAllTransactions();
      final salary = await DbHelper.instance.getSalaryDay();
      final balances = await DbHelper.instance.getAccountBalances();
      final accounts = await DbHelper.instance.getAccounts();
      final budget = await DbHelper.instance.getMonthlyBudget();
      final recurring = await DbHelper.instance.getRecurring();
      final receiptIds = await DbHelper.instance.getReceiptIds();
      NotificationService.instance.refreshUnreadCount();
      if (mounted) {
        setState(() {
          _transactions = data;
          _totalBalance = balances.values.fold(0.0, (a, b) => a + b);
          _accountCount = balances.length;
          _accountNames = {for (final a in accounts) a.id!: a.name};
          _accounts = accounts;
          _accountBalances = balances;
          _budget = budget;
          _recurring = recurring;
          _receiptIds = receiptIds;
          if (!_periodInitialized || salary != _salaryDay) {
            _salaryDay = salary;
            _periodInitialized = true;
            _selectedDate = _currentAnchor();
            _isDaySpecific = false;
          } else if (!isDaySpecific) {
            _selectedDate = BudgetPeriod.follow(
              shown: selectedDate,
              previous: _lastAnchor,
              current: _currentAnchor(),
            );
          }
          _lastAnchor = _currentAnchor();
          _hasLoaded = true;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _selectedDate ??= DateTime.now();
    _isDaySpecific ??= false;
    final curDate = selectedDate;
    final daySpecific = isDaySpecific;
    final period = BudgetPeriod.forMonth(curDate.year, curDate.month, _salaryDay);

    final String query = _effectiveSearchController.text.trim().toLowerCase();
    final bool isSearching = query.isNotEmpty;
    final bool isFiltering = isSearching ||
        _selectedTypeFilter != null ||
        _selectedCategoryId != null;

    // Ringkasan bulanan (overview saldo bulan terpilih)
    final monthlyTransactions = _transactions.where((tx) {
      if (daySpecific) {
        return tx.date.year == curDate.year &&
            tx.date.month == curDate.month &&
            tx.date.day == curDate.day;
      } else {
        return period.contains(tx.date);
      }
    }).toList();

    double totalIncome = 0;
    double totalExpense = 0;
    for (var tx in monthlyTransactions) {
      if (tx.type == TransactionType.income) {
        totalIncome += tx.amount;
      } else {
        totalExpense += tx.amount;
      }
    }
    final double balance = totalIncome - totalExpense;

    // Filter transaksi berdasarkan pencarian, tipe, kategori, dan periode
    final filteredTransactions = _transactions.where((tx) {
      // 1. Filter tanggal / periode (jika aktif mode cari semua periode saat mencari, lewati filter tanggal)
      if (!(_isSearchAllPeriod && isSearching)) {
        if (daySpecific) {
          final matchDate = tx.date.year == curDate.year &&
              tx.date.month == curDate.month &&
              tx.date.day == curDate.day;
          if (!matchDate) return false;
        } else {
          if (!period.contains(tx.date)) return false;
        }
      }

      // 2. Filter tipe transaksi
      if (_selectedTypeFilter != null && tx.type != _selectedTypeFilter) {
        return false;
      }

      // 3. Filter kategori
      if (_selectedCategoryId != null && tx.categoryId != _selectedCategoryId) {
        return false;
      }

      // 4. Pencarian kata kunci (nama transaksi, catatan, atau kategori)
      if (isSearching) {
        final cat = DefaultCategories.byId(tx.categoryId);
        final titleMatch = tx.title.toLowerCase().contains(query);
        final noteMatch = tx.note?.toLowerCase().contains(query) ?? false;
        final catMatch = cat != null &&
            (cat.name.toLowerCase().contains(query) ||
                _categoryLabel(cat).toLowerCase().contains(query));
        if (!titleMatch && !noteMatch && !catMatch) {
          return false;
        }
      }

      return true;
    }).toList();

    // Group transactions by Date String (e.g. '16 Sept Wednesday')
    int sectionCounter = 0;
    final Map<String, List<TransactionModel>> grouped = {};
    for (var tx in filteredTransactions) {
      final dateKey = (tx.date.year == DateTime.now().year)
          ? DateFormat('d MMM EEEE').format(tx.date)
          : DateFormat('d MMM yyyy EEEE').format(tx.date);
      if (!grouped.containsKey(dateKey)) {
        grouped[dateKey] = [];
      }
      grouped[dateKey]!.add(tx);
    }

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
            // App Logo Icon (Wallet -> Home)
            Tooltip(
              message: AppStrings.t('nav.home'),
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
                      color: AppColors.mintAccentBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.mintAccentBorder,
                        width: 1,
                      ),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(3),
                      child: ShibaMascot(pose: ShibaPose.avatar, size: 28),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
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
                  AppStrings.t('home.greeting'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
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
              message: AppStrings.t('nav.profile'),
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
                      backgroundColor: AppColors.peachAccentBg,
                      child: const StickerIcon('nav_profile', size: 22),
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
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : ShibaRefresh(
              onRefresh: loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Total saldo semua dompet (ketuk untuk kelola dompet)
                      FadeInSlide(
                        index: 0,
                        child: _buildHeroCard(
                          expenses: totalExpense,
                          income: totalIncome,
                          balance: balance,
                        ),
                      ),
                      if (!daySpecific && _salaryDay != 1) ...[
                        const SizedBox(height: 8),
                        Text(
                          AppStrings.t('home.period', args: {'period': period.label()}),
                          style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                        ),
                      ],
                      if (daySpecific) ...[
                        const SizedBox(height: 10),
                        _buildFilterActiveBanner(),
                      ],
                      const SizedBox(height: 14),
                      FadeInSlide(
                        index: 1,
                        child: ShibaCard(
                          transactions: _transactions,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const ShibaProfileScreen()),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FadeInSlide(index: 1, child: _buildSafeToSpend()),
                      if (_accounts.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        FadeInSlide(index: 2, child: _buildWalletStrip()),
                      ],
                      const SizedBox(height: 16),

                      // Search & Quick Filter Controls
                      _buildSearchAndFilterSection(isFiltering, filteredTransactions.length),
                      const SizedBox(height: 14),

                      if (filteredTransactions.isEmpty)
                        _buildEmptyState(isFiltering: isFiltering)
                      else
                        ...grouped.entries.map((entry) {
                          double groupExpense = 0;
                          double groupIncome = 0;
                          for (var item in entry.value) {
                            if (item.type == TransactionType.expense) {
                              groupExpense += item.amount;
                            } else {
                              groupIncome += item.amount;
                            }
                          }

                          return FadeInSlide(
                            key: ValueKey(entry.key),
                            index: 3 + sectionCounter++,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 16.0),
                              child: _buildDateSection(
                                dateTitle: entry.key,
                                expensesText: groupExpense > 0 ? AppFormatters.formatCurrency(groupExpense) : AppFormatters.formatCurrency(0),
                                incomeText: groupIncome > 0 ? AppFormatters.formatCurrency(groupIncome) : null,
                                items: entry.value,
                              ),
                            ),
                          );
                        }),

                      // Bottom padding to avoid overlapping floating nav bar
                      const SizedBox(height: 90),
                    ],
                  ),
                ),
              ),
            ),
    ),
    );
  }

  /// "Aman dipakai hari ini" (selalu untuk hari ini, tidak ikut filter tanggal).
  Widget _buildSafeToSpend() {
    final now = DateTime.now();
    final end = BudgetPeriod.current(now, _salaryDay).end;
    return SafeToSpendCard(
      data: DailyAllowance.compute(
        transactions: _transactions,
        budget: _budget,
        salaryDay: _salaryDay,
        now: now,
        reserved: Recurrence.reservedExpenses(_recurring, now, end),
      ),
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const BudgetScreen()),
        );
        if (mounted) loadData();
      },
    );
  }

  /// Nama kategori sesuai bahasa aktif.
  String _categoryLabel(CategoryModel? cat) => cat == null
      ? AppStrings.t('common.other')
      : AppStrings.category(cat.id, fallback: cat.name);

  Widget _buildFilterActiveBanner() {
    final curDate = selectedDate;
    final dateStr = DateFormat('d MMMM yyyy').format(curDate);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.mintSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.mintSoftBorder,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                Icons.calendar_today_rounded,
                size: 15,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                AppStrings.t('home.filter_date', args: {'date': dateStr}),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          InkWell(
            onTap: () {
              setState(() {
                _isDaySpecific = false;
              });
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.mintSoftBorder,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    AppStrings.t('home.view_month'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.close_rounded,
                    size: 13,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({required bool isFiltering}) {
    final curDate = selectedDate;
    final daySpecific = isDaySpecific;
    final String titleText;
    final String subtitleText;

    if (isFiltering) {
      titleText = AppStrings.t('home.empty_no_match');
      subtitleText = AppStrings.t('home.empty_no_match_sub');
    } else if (_transactions.isEmpty) {
      titleText = AppStrings.t('home.empty_none');
      subtitleText = AppStrings.t('home.empty_none_sub');
    } else if (daySpecific) {
      final dateStr = DateFormat('d MMMM yyyy').format(curDate);
      titleText = AppStrings.t('home.empty_day', args: {'d': dateStr});
      subtitleText = AppStrings.t('home.empty_day_sub');
    } else {
      final monthStr = _salaryDay == 1
          ? DateFormat('MMMM yyyy').format(curDate)
          : BudgetPeriod.forMonth(curDate.year, curDate.month, _salaryDay).label();
      titleText = AppStrings.t('home.empty_month', args: {'m': monthStr});
      subtitleText = AppStrings.t('home.empty_month_sub');
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      margin: const EdgeInsets.only(top: 14),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.borderSubtle,
          width: 1.2,
        ),
      ),
      child: Column(
        children: [
          if (isFiltering)
            const StickerIcon('n_search', size: 72)
          else
            const ReactiveShiba(pose: ShibaPose.sleepy, size: 130),
          const SizedBox(height: 16),
          Text(
            titleText,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitleText,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textMuted,
              height: 1.4,
            ),
          ),
          if (isFiltering) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                elevation: 0,
              ),
              onPressed: _resetAllFilters,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: Text(
                AppStrings.t('home.reset_all'),
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
          ] else if (_transactions.isNotEmpty &&
              (daySpecific ||
                  curDate.month != _currentAnchor().month ||
                  curDate.year != _currentAnchor().year)) ...[
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _selectedDate = _currentAnchor();
                  _isDaySpecific = false;
                });
              },
              icon: Icon(Icons.restore_rounded, size: 16, color: AppColors.primary),
              label: Text(
                AppStrings.t('home.back_current'),
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: TextButton.styleFrom(
                backgroundColor: AppColors.mintAccentBg,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // --- Search & Filter Controls Widget ---
  Widget _buildSearchAndFilterSection(bool isFiltering, int resultCount) {
    final selectedCat = _selectedCategoryId != null
        ? DefaultCategories.byId(_selectedCategoryId!)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Search Bar
        Container(
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _effectiveSearchController.text.isNotEmpty
                  ? AppColors.primary.withValues(alpha: 0.6)
                  : AppColors.borderSubtle,
              width: 1.1,
            ),
          ),
          child: Row(
            children: [
              const SizedBox(width: 12),
              Icon(
                Icons.search_rounded,
                size: 20,
                color: _effectiveSearchController.text.isNotEmpty ? AppColors.primary : AppColors.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _effectiveSearchController,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    hintText: AppStrings.t('home.search_hint'),
                    hintStyle: TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              if (_effectiveSearchController.text.isNotEmpty)
                IconButton(
                  icon: Icon(Icons.clear_rounded, size: 18, color: AppColors.textMuted),
                  onPressed: () {
                    _effectiveSearchController.clear();
                    setState(() {});
                  },
                ),
              const SizedBox(width: 4),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // 2. Horizontal Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              // Type: Semua
              _buildFilterChip(
                label: AppStrings.t('common.all'),
                isSelected: _selectedTypeFilter == null,
                onTap: () {
                  setState(() => _selectedTypeFilter = null);
                },
              ),
              const SizedBox(width: 8),

              // Type: Pengeluaran
              _buildFilterChip(
                label: AppStrings.t('common.expense'),
                icon: Icons.arrow_downward_rounded,
                isSelected: _selectedTypeFilter == TransactionType.expense,
                activeColor: AppColors.expense,
                onTap: () {
                  setState(() {
                    _selectedTypeFilter = (_selectedTypeFilter == TransactionType.expense)
                        ? null
                        : TransactionType.expense;
                  });
                },
              ),
              const SizedBox(width: 8),

              // Type: Pemasukan
              _buildFilterChip(
                label: AppStrings.t('common.income'),
                icon: Icons.arrow_upward_rounded,
                isSelected: _selectedTypeFilter == TransactionType.income,
                activeColor: AppColors.income,
                onTap: () {
                  setState(() {
                    _selectedTypeFilter = (_selectedTypeFilter == TransactionType.income)
                        ? null
                        : TransactionType.income;
                  });
                },
              ),
              const SizedBox(width: 8),

              // Category Filter Button
              _buildFilterChip(
                label: selectedCat != null ? _categoryLabel(selectedCat) : AppStrings.t('home.category'),
                icon: selectedCat != null ? selectedCat.icon : Icons.tune_rounded,
                isSelected: selectedCat != null,
                activeColor: AppColors.primary,
                trailing: selectedCat != null
                    ? GestureDetector(
                        onTap: () => setState(() => _selectedCategoryId = null),
                        child: const Padding(
                          padding: EdgeInsets.only(left: 4.0),
                          child: Icon(Icons.close_rounded, size: 14),
                        ),
                      )
                    : const Icon(Icons.arrow_drop_down_rounded, size: 18),
                onTap: _showCategoryFilterModal,
              ),

              // Search All Period Toggle (hanya muncul saat mencari kata kunci)
              if (_effectiveSearchController.text.isNotEmpty) ...[
                const SizedBox(width: 8),
                _buildFilterChip(
                  label: _isSearchAllPeriod ? AppStrings.t('home.all_period') : AppStrings.t('home.this_month'),
                  icon: Icons.date_range_rounded,
                  isSelected: _isSearchAllPeriod,
                  activeColor: AppColors.primary,
                  onTap: () {
                    setState(() => _searchAllPeriod = !_isSearchAllPeriod);
                  },
                ),
              ],

              // Reset All Filters Button
              if (isFiltering) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: _resetAllFilters,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.peachSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.peachSoftBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.refresh_rounded, size: 14, color: AppColors.expense),
                        SizedBox(width: 4),
                        Text(
                          AppStrings.t('common.reset'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.expense,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. Section Header: Title & Result Count Badge
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isFiltering ? AppStrings.t('home.search_results') : AppStrings.t('home.history'),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            if (isFiltering)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                decoration: BoxDecoration(
                  color: AppColors.mintAccentBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  AppStrings.t('analytics.n_tx', args: {'n': '$resultCount'}),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterChip({
    required String label,
    IconData? icon,
    required bool isSelected,
    VoidCallback? onTap,
    Color? activeColor,
    Widget? trailing,
  }) {
    final effectiveColor = activeColor ?? AppColors.primary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
          decoration: BoxDecoration(
            color: isSelected
                ? effectiveColor.withValues(alpha: 0.14)
                : AppColors.cardSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? effectiveColor : AppColors.borderSubtle,
              width: isSelected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: isSelected ? effectiveColor : AppColors.textMuted,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? effectiveColor : AppColors.onSurface,
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }

  void _showCategoryFilterModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.75,
          ),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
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

              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.t('home.pick_category'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  if (_selectedCategoryId != null)
                    TextButton(
                      onPressed: () {
                        setState(() => _selectedCategoryId = null);
                        Navigator.pop(ctx);
                      },
                      child: Text(
                        AppStrings.t('home.reset_filter'),
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    )
                  else
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: AppColors.textMuted),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // Category List
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  children: [
                    // All Categories Option
                    _buildCategoryOptionTile(
                      ctx: ctx,
                      title: AppStrings.t('home.all_categories'),
                      color: AppColors.primary,
                      isSelected: _selectedCategoryId == null,
                      onTap: () {
                        setState(() => _selectedCategoryId = null);
                        Navigator.pop(ctx);
                      },
                    ),
                    const SizedBox(height: 14),

                    // Section: Pengeluaran
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        AppStrings.t('home.cat_expense'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    ...DefaultCategories.forType(expense: true, include: _selectedCategoryId).map((cat) {
                      return _buildCategoryOptionTile(
                        ctx: ctx,
                        title: _categoryLabel(cat),
                        categoryId: cat.id,
                        color: cat.color,
                        isSelected: _selectedCategoryId == cat.id,
                        onTap: () {
                          setState(() => _selectedCategoryId = cat.id);
                          Navigator.pop(ctx);
                        },
                      );
                    }),
                    const SizedBox(height: 14),

                    // Section: Pemasukan
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        AppStrings.t('home.cat_income'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    ...DefaultCategories.forType(expense: false, include: _selectedCategoryId).map((cat) {
                      return _buildCategoryOptionTile(
                        ctx: ctx,
                        title: _categoryLabel(cat),
                        categoryId: cat.id,
                        color: cat.color,
                        isSelected: _selectedCategoryId == cat.id,
                        onTap: () {
                          setState(() => _selectedCategoryId = cat.id);
                          Navigator.pop(ctx);
                        },
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoryOptionTile({
    required BuildContext ctx,
    required String title,
    String? categoryId,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: isSelected ? color.withValues(alpha: 0.12) : AppColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected ? color : AppColors.borderSubtle,
          width: isSelected ? 1.4 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                categoryId != null
                    ? StickerIcon.category(categoryId, size: 34)
                    : const StickerIcon('s_widget', size: 34),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
                if (isSelected)
                  Icon(Icons.check_circle_rounded, size: 20, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _resetAllFilters() {
    setState(() {
      _effectiveSearchController.clear();
      _selectedTypeFilter = null;
      _selectedCategoryId = null;
      _searchAllPeriod = false;
    });
  }

  /// Membuka modal pemilih bulan & tahun atau kalender tanggal spesifik
  void _showDateFilterModal() {
    final curDate = selectedDate;
    final daySpecific = isDaySpecific;
    int pickerYear = curDate.year;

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

                  // Header Row: Title & Quick Reset Button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.t('home.pick_period'),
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
                            _selectedDate = _currentAnchor();
                            _isDaySpecific = false;
                          });
                          Navigator.pop(bottomSheetContext);
                        },
                        icon: const Icon(Icons.today_rounded, size: 16),
                        label: Text(
                          AppStrings.t('home.this_month'),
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
                      final bool isSelected = !daySpecific &&
                          curDate.year == pickerYear &&
                          curDate.month == monthVal;
                      final bool isCurrentMonth =
                          currentNow.year == pickerYear && currentNow.month == monthVal;

                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _selectedDate = DateTime(pickerYear, monthVal, 1);
                              _isDaySpecific = false;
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
                  const SizedBox(height: 16),

                  // Option to pick a specific Date / Day via Calendar Picker
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.onSurface,
                      side: BorderSide(color: AppColors.borderStrong, width: 1.2),
                      backgroundColor: AppColors.cardSurfaceAlt,
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () async {
                      Navigator.pop(bottomSheetContext);
                      final picked = await showDatePicker(
                        context: this.context,
                        initialDate: selectedDate.isBefore(DateTime(2020))
                            ? DateTime(2020)
                            : (selectedDate.isAfter(DateTime(2035))
                                ? DateTime(2035)
                                : selectedDate),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) {
                        setState(() {
                          _selectedDate = picked;
                          _isDaySpecific = true;
                        });
                      }
                    },
                    icon: Icon(Icons.event_note_rounded, size: 18, color: AppColors.primary),
                    label: Text(
                      AppStrings.pick('Pilih tanggal tertentu', 'Pick a specific day'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// Kartu hero: total saldo semua dompet + ringkasan periode terpilih, dengan shiba mengintip.
  void _onShibaTap() {
    final keys = ShibaMoodEngine.tapKeys;
    String next;
    do {
      next = AppStrings.t(keys[_random.nextInt(keys.length)]);
    } while (next == _tapBubble && keys.length > 1);
    _bubbleTimer?.cancel();
    setState(() => _tapBubble = next);
    _bubbleTimer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _tapBubble = null);
    });
  }

  Widget _buildHeroCard({
    required double expenses,
    required double income,
    required double balance,
  }) {
    final mood = ShibaMoodEngine.compute(
      transactions: _transactions,
      budget: _budget,
      salaryDay: _salaryDay,
      now: DateTime.now(),
      categoryName: (id) => AppStrings.category(id),
    );
    final bubbleText = _tapBubble ?? AppStrings.t(mood.bubbleKey, args: mood.args);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 76),
          child: GlassCard(
            radius: 30,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WalletsScreen()),
              );
              if (mounted) loadData();
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${AppStrings.t('home.total_balance')} · ${AppStrings.t('home.wallet_count', args: {'n': '$_accountCount'})}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildPeriodPill(),
                  ],
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AnimatedAmount(
                    value: _totalBalance,
                    format: AppFormatters.formatCurrency,
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                      color: _totalBalance < 0 ? AppColors.expense : AppColors.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _buildHeroChip(
                        label: AppStrings.t('common.in'),
                        value: income,
                        background: AppColors.mintAccentBg,
                        valueColor: AppColors.income,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildHeroChip(
                        label: AppStrings.t('common.out'),
                        value: expenses,
                        background: AppColors.peachSoft,
                        valueColor: AppColors.expense,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildHeroChip(
                        label: AppStrings.t('home.balance'),
                        value: balance,
                        background: AppColors.chipSurface,
                        valueColor: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 4,
          right: 124,
          top: 26,
          child: Align(
            alignment: Alignment.centerLeft,
            child: GlassCard(
              blur: false,
              radius: 18,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: ScaleTransition(scale: anim, child: child),
                ),
                child: Text(
                  bubbleText,
                  key: ValueKey(bubbleText),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: 22,
          top: 0,
          child: ReactiveShiba(
            pose: mood.pose,
            size: 88,
            onTap: _onShibaTap,
          ),
        ),
      ],
    );
  }

  Widget _buildHeroChip({
    required String label,
    required double value,
    required Color background,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: background.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: AppColors.isDark ? 0.08 : 0.85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 1),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: AnimatedAmount(
              value: value,
              format: AppFormatters.formatCurrency,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Pil pemilih bulan/tanggal (membuka filter tanggal).
  /// Deretan dompet beserta saldonya; ketuk untuk membuka halaman kelola dompet.
  Widget _buildWalletStrip() {
    Future<void> openWallets() async {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const WalletsScreen()),
      );
      if (mounted) loadData();
    }

    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        clipBehavior: Clip.none,
        itemCount: _accounts.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          if (i == _accounts.length) {
            return GestureDetector(
              onTap: openWallets,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.tune_rounded,
                        size: 16, color: AppColors.accentOnSoft),
                    const SizedBox(width: 6),
                    Text(
                      AppStrings.t('home.manage_wallets'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.accentOnSoft,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          final a = _accounts[i];
          final bal = _accountBalances[a.id] ?? 0;
          return GlassCard(
            blur: false,
            radius: 20,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            onTap: openWallets,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                StickerIcon.emoji(a.emoji, size: 34),
                const SizedBox(width: 8),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.name,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      AppFormatters.formatCurrency(bal),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: bal < 0 ? AppColors.expense : AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPeriodPill() {
    final curDate = selectedDate;
    final daySpecific = isDaySpecific;
    final yearStr = DateFormat('yyyy').format(curDate);
    final monthStr = daySpecific
        ? DateFormat('d MMM').format(curDate)
        : DateFormat('MMM').format(curDate);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _showDateFilterModal,
        borderRadius: BorderRadius.circular(16),
        splashColor: AppColors.primary.withValues(alpha: 0.12),
        highlightColor: AppColors.primary.withValues(alpha: 0.08),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: daySpecific ? AppColors.mintSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: daySpecific ? AppColors.primary : AppColors.borderStrong,
              width: 1.2,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                yearStr,
                style: TextStyle(
                  fontSize: 9.5,
                  color: daySpecific ? AppColors.primary : AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    monthStr,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: daySpecific ? AppColors.primary : AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 15,
                    color: daySpecific ? AppColors.primary : AppColors.onSurface,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateSection({
    required String dateTitle,
    required String expensesText,
    String? incomeText,
    required List<TransactionModel> items,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                dateTitle,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 8),
              // Hari dengan pemasukan dan pengeluaran besar: mengecil supaya tetap satu baris.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: '${AppStrings.t('common.out')}: ',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                        TextSpan(
                          text: expensesText,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (incomeText != null) ...[
                    const SizedBox(width: 8),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '${AppStrings.t('common.in')}: ',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                          TextSpan(
                            text: incomeText,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),

        // Group Card Container
        GlassCard(
          blur: false,
          radius: 22,
          padding: EdgeInsets.zero,
          child: Column(
            children: List.generate(items.length, (index) {
              final item = items[index];
              final bool isLast = index == items.length - 1;
              return Column(
                children: [
                  _buildTransactionTile(item),
                  if (!isLast)
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.divider,
                      indent: 14,
                      endIndent: 14,
                    ),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionTile(TransactionModel tx) {
    final cat = DefaultCategories.byId(tx.categoryId);
    final bool isExpense = tx.type == TransactionType.expense;

    final formattedAmt = (isExpense ? '-' : '+') + AppFormatters.formatCurrency(tx.amount);

    return Dismissible(
      key: ValueKey(tx.id ?? tx.date.millisecondsSinceEpoch),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.peachSoftBorder,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Icon(Icons.delete_outline_rounded, color: AppColors.expense),
      ),
      onDismissed: (_) {
        // Keluarkan item dari list secara sinkron agar widget Dismissible
        // tidak tertinggal di tree sebelum proses hapus database selesai.
        setState(() {
          _transactions = _transactions.where((t) => !identical(t, tx)).toList();
        });
        _deleteTransaction(tx);
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showTransactionDetailModal(tx),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 11.0),
            child: Row(
              children: [
                // Ikon stiker kategori
                StickerIcon.category(tx.categoryId, size: 42),
                const SizedBox(width: 14),

                // Title / Note
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tx.title.isNotEmpty ? tx.title : _categoryLabel(cat),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      if (tx.note != null && tx.note!.isNotEmpty && tx.note != tx.title)
                        Text(
                          tx.note!,
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textFaint,
                          ),
                        ),
                      if (_walletLabel(tx) != null)
                        Row(
                          children: [
                            const StickerIcon('w_purse', size: 14, bare: true),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                _walletLabel(tx)!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      if (_receiptIds.contains(tx.id))
                        Row(
                          children: [
                            Icon(Icons.attach_file_rounded,
                                size: 12, color: AppColors.accentOnSoft),
                            const SizedBox(width: 2),
                            Text(
                              AppStrings.t('receipt.badge'),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.accentOnSoft,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),

                // Amount
                Text(
                  formattedAmt,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isExpense ? AppColors.expense : AppColors.income,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showTransactionDetailModal(TransactionModel tx) {
    final cat = DefaultCategories.byId(tx.categoryId);
    final bool isExpense = tx.type == TransactionType.expense;
    final formattedAmt = (isExpense ? '-' : '+') + AppFormatters.formatCurrency(tx.amount);
    final dateFormatted = DateFormat('EEEE, d MMMM yyyy • HH:mm').format(tx.date);
    final receipt = _receiptIds.contains(tx.id) ? DbHelper.instance.getReceipt(tx.id!) : null;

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
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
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

              // Icon & Title & Type
              Row(
                children: [
                  StickerIcon.category(tx.categoryId, size: 52),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tx.title.isNotEmpty ? tx.title : _categoryLabel(cat),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _walletLabel(tx) == null
                              ? _categoryLabel(cat)
                              : '${_categoryLabel(cat)} · ${_walletLabel(tx)}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isExpense ? AppColors.peachSoft : AppColors.mintSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      isExpense ? AppStrings.t('common.expense') : AppStrings.t('common.income'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isExpense ? AppColors.expense : AppColors.income,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Nominal Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  children: [
                    Text(
                      AppStrings.t('home.total_nominal'),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formattedAmt,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: isExpense ? AppColors.expense : AppColors.income,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.calendar_today_outlined, size: 13, color: AppColors.textMuted),
                        const SizedBox(width: 6),
                        Text(
                          dateFormatted,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (tx.note != null && tx.note!.isNotEmpty && tx.note != tx.title) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.cardSurfaceAlt,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.notes_rounded, size: 16, color: AppColors.textMuted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tx.note!,
                          style: TextStyle(fontSize: 12.5, color: AppColors.onSurface),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_receiptIds.contains(tx.id)) ...[
                const SizedBox(height: 12),
                FutureBuilder<Uint8List?>(
                  future: receipt,
                  builder: (context, snapshot) => SizedBox(
                    height: 130,
                    width: 100,
                    child: snapshot.data == null
                        ? null
                        : ReceiptThumbnail(image: snapshot.data!),
                  ),
                ),
              ],
              const SizedBox(height: 20),

              // Action Buttons: Edit & Delete
              Row(
                children: [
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
                      onPressed: () async {
                        Navigator.pop(bottomSheetContext);
                        final result = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AddTransactionScreen(initialTransaction: tx),
                          ),
                        );
                        if (result == true) {
                          loadData();
                          NotificationService.instance.refreshUnreadCount();
                        }
                      },
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: Text(
                        AppStrings.t('home.edit_tx'),
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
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
                      _deleteTransaction(tx);
                    },
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    tooltip: AppStrings.t('home.delete_tooltip'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  /// Hapus langsung (tanpa dialog konfirmasi) dengan tombol Urungkan di snackbar. Dipakai tombol
  /// hapus dan geser ke kiri.
  Future<void> _deleteTransaction(TransactionModel tx) async {
    if (tx.id == null) return;
    Haptics.light();
    await DbHelper.instance.deleteTransaction(tx.id!);
    await loadData();
    NotificationService.instance.refreshUnreadCount();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(AppStrings.t('home.deleted')),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: AppStrings.t('common.undo'),
          onPressed: () async {
            // Kembalikan dengan id yang sama supaya urutan & tautannya tidak berubah.
            await DbHelper.instance.insertTransaction(tx);
            Haptics.success();
            await loadData();
            NotificationService.instance.refreshUnreadCount();
          },
        ),
      ),
    );
  }
}
