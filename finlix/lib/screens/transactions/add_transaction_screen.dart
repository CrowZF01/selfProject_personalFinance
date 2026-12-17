import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/data/default_categories.dart';
import '../../core/database/db_helper.dart';
import '../../core/utils/formatters.dart';
import '../../models/account_model.dart';
import '../../models/transaction_model.dart';

class AddTransactionScreen extends StatefulWidget {
  final TransactionModel? initialTransaction;

  const AddTransactionScreen({
    super.key,
    this.initialTransaction,
  });

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  bool _isExpense = true;
  String _amount = '18.50';
  String _note = 'Coffee';
  int _selectedCategoryIndex = 0;
  DateTime? _selectedDate;
  List<AccountModel> _accounts = [];
  int? _accountId;

  DateTime get selectedDate => _selectedDate ?? DateTime.now();

  Future<void> _loadAccounts() async {
    final accounts = await DbHelper.instance.getAccounts();
    final defaultId = await DbHelper.instance.getDefaultAccountId();
    if (!mounted) return;
    setState(() {
      _accounts = accounts;
      final wanted = _accountId ?? defaultId;
      _accountId = accounts.any((a) => a.id == wanted) ? wanted : defaultId;
    });
  }

  @override
  void initState() {
    super.initState();
    _accountId = widget.initialTransaction?.accountId;
    _loadAccounts();
    if (widget.initialTransaction != null) {
      final tx = widget.initialTransaction!;
      _isExpense = tx.type == TransactionType.expense;
      _selectedDate = tx.date;
      _note = (tx.note != null && tx.note!.isNotEmpty) ? tx.note! : tx.title;
      if (AppFormatters.isIdr) {
        _amount = tx.amount.round().toString();
      } else {
        _amount = (tx.amount % 1 == 0)
            ? tx.amount.toInt().toString()
            : tx.amount.toStringAsFixed(2);
      }

      final list = _isExpense
          ? DefaultCategories.expenseCategories
          : DefaultCategories.incomeCategories;
      final idx = list.indexWhere((c) => c.id == tx.categoryId);
      if (idx != -1) {
        _selectedCategoryIndex = idx;
      }
    } else {
      _selectedDate = DateTime.now();
      _amount = AppFormatters.isIdr ? '25000' : '18.50';
    }
  }

  String get _displayAmount {
    if (AppFormatters.isIdr) {
      final parsed = double.tryParse(_amount) ?? 0;
      return NumberFormat('#,##0', 'id_ID').format(parsed.round());
    }
    return _amount;
  }

  List<Map<String, dynamic>> get _categories {
    final list = _isExpense
        ? DefaultCategories.expenseCategories
        : DefaultCategories.incomeCategories;
    return list
        .map((c) => {
              'id': c.id,
              'label': c.name,
              'icon': c.icon,
              'color': c.color,
              'bgColor': _isExpense
                  ? AppColors.pastelOrange
                  : AppColors.mintAccentBg,
            })
        .toList();
  }

  void _onKeyPress(String val) {
    setState(() {
      if (val == 'C') {
        _amount = '0';
      } else if (val == 'DEL') {
        if (_amount.isNotEmpty && _amount != '0') {
          _amount = _amount.substring(0, _amount.length - 1);
          if (_amount.isEmpty) _amount = '0';
        }
      } else if (val == '.') {
        if (AppFormatters.isIdr) return; // IDR has no decimals
        if (!_amount.contains('.')) {
          _amount = '$_amount.';
        }
      } else if (val == '000') {
        if (_amount != '0') {
          _amount = '${_amount}000';
        }
      } else if (val == '00') {
        if (_amount != '0') {
          if (_amount.contains('.')) {
            final parts = _amount.split('.');
            if (parts.length > 1 && parts[1].length < 2) {
              final needed = 2 - parts[1].length;
              if (needed == 2) {
                _amount = '${_amount}00';
              } else if (needed == 1) {
                _amount = '${_amount}0';
              }
            }
          } else {
            _amount = '${_amount}00';
          }
        }
      } else {
        // Number key (0-9)
        if (!AppFormatters.isIdr && _amount.contains('.')) {
          final parts = _amount.split('.');
          if (parts.length > 1 && parts[1].length >= 2) {
            // Already has 2 decimal digits, prevent extra digits
            return;
          }
        }
        if (_amount == '0') {
          _amount = val;
        } else {
          _amount = '$_amount$val';
        }
      }
    });
  }

  void _showEditNoteDialog() {
    final controller = TextEditingController(text: _note);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Edit Note / Description',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Enter description...',
            filled: true,
            fillColor: AppColors.cardSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.borderSubtle),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00583A),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              setState(() {
                final text = controller.text.trim();
                _note = text.isNotEmpty ? text : _categories[_selectedCategoryIndex]['label'];
              });
              Navigator.pop(context);
            },
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  String _formatDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final check = DateTime(date.year, date.month, date.day);

    if (check == today) {
      return 'Today';
    } else if (check == yesterday) {
      return 'Yesterday';
    } else if (check.year == now.year) {
      return DateFormat('d MMM').format(date);
    } else {
      return DateFormat('d MMM yyyy').format(date);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (pickerCtx, child) {
        return Theme(
          data: Theme.of(pickerCtx).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: AppColors.background,
              onSurface: AppColors.onSurface,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        final now = DateTime.now();
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          now.hour,
          now.minute,
          now.second,
        );
      });
    }
  }

  bool _isSaving = false;

  /// Save the transaction to SQLite and close the screen.
  Future<void> _saveTransaction() async {
    if (_isSaving) return;

    final parsedAmount = double.tryParse(_amount.replaceAll(',', ''));
    if (parsedAmount == null || parsedAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nominal uang yang valid')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final selectedCat = _categories[_selectedCategoryIndex];
      final catId = selectedCat['id'] as String? ?? 'cat_unknown';

      if (widget.initialTransaction != null) {
        final tx = TransactionModel(
          id: widget.initialTransaction!.id,
          title: _note.isNotEmpty ? _note : (selectedCat['label'] as String? ?? 'Transaction'),
          amount: parsedAmount,
          type: _isExpense ? TransactionType.expense : TransactionType.income,
          categoryId: catId,
          date: selectedDate,
          note: _note,
          accountId: _accountId,
        );

        await DbHelper.instance.updateTransaction(tx);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Transaksi berhasil diperbarui!'),
              backgroundColor: Color(0xFF00583A),
            ),
          );
          Navigator.pop(context, true);
        }
      } else {
        final tx = TransactionModel(
          title: _note.isNotEmpty ? _note : (selectedCat['label'] as String? ?? 'Transaction'),
          amount: parsedAmount,
          type: _isExpense ? TransactionType.expense : TransactionType.income,
          categoryId: catId,
          date: selectedDate,
          note: _note,
          accountId: _accountId,
        );

        await DbHelper.instance.insertTransaction(tx);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Transaksi berhasil disimpan!'),
              backgroundColor: Color(0xFF00583A),
            ),
          );
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan: $e'),
            backgroundColor: AppColors.expense,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _selectedDate ??= DateTime.now();
    final curDate = selectedDate;
    final now = DateTime.now();
    final isCustomDate = curDate.year != now.year ||
        curDate.month != now.month ||
        curDate.day != now.day;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12.0),
          child: IconButton(
            icon: Container(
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
                size: 22,
              ),
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Text(
          widget.initialTransaction != null ? 'Edit Transaction' : 'Add Transaction',
          style: TextStyle(
            color: AppColors.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          // Date Selector Pill (Clickable)
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: isCustomDate ? AppColors.mintSoft : AppColors.cardSurfaceAlt,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isCustomDate ? AppColors.primary : AppColors.borderStrong,
                    width: 1.1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 13,
                      color: isCustomDate ? AppColors.primary : AppColors.peachText,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _formatDateLabel(curDate),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isCustomDate ? AppColors.primary : AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Profile Avatar
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              radius: 17,
              backgroundColor: AppColors.mintAccentBg,
              child: CircleAvatar(
                radius: 15,
                backgroundColor: AppColors.pastelOrange,
                child: Icon(
                  Icons.person_rounded,
                  size: 20,
                  color: AppColors.peachText,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Expense / Income Segment Switcher
                    _buildTypeSegmentSwitcher(),
                    const SizedBox(height: 12),

                    // Amount & Note Card
                    _buildAmountCard(),
                    const SizedBox(height: 12),

                    // Pilih dompet (hanya tampil bila punya lebih dari satu)
                    if (_accounts.length > 1) ...[
                      _buildAccountChips(),
                      const SizedBox(height: 12),
                    ],
                    const SizedBox(height: 4),

                    // Category Section Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Select Category',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF555555),
                          ),
                        ),
                        Text(
                          'Horizontal scroll',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textFaint,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Categories Horizontal Scroll List
                    _buildCategoryChips(),
                  ],
                ),
              ),
            ),

            // Bottom Numeric Keypad
            _buildNumericKeypad(),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeSegmentSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.cardSurfaceAlt,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.borderSubtle,
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          // Expense Button
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _isExpense = true;
                  _selectedCategoryIndex = 0;
                  _note = DefaultCategories.expenseCategories.first.name;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: _isExpense ? AppColors.pastelOrange : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: AppColors.peachText,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Expense',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: _isExpense ? FontWeight.w700 : FontWeight.w500,
                        color: _isExpense ? AppColors.peachText : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Income Button
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _isExpense = false;
                  _selectedCategoryIndex = 0;
                  _note = DefaultCategories.incomeCategories.first.name;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: !_isExpense ? AppColors.mintAccentBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Income',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: !_isExpense ? FontWeight.w700 : FontWeight.w500,
                        color: !_isExpense ? AppColors.primary : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardSurfaceAlt,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.borderSubtle,
          width: 1.2,
        ),
      ),
      child: Column(
        children: [
          // Header: EXPENSE AMOUNT + Wallet Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _isExpense ? AppColors.peachText : AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _isExpense ? 'EXPENSE AMOUNT' : 'INCOME AMOUNT',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: _isExpense ? AppColors.peachText : AppColors.primary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE9FE),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFDDD6FE), width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.account_balance_wallet_rounded,
                      size: 13,
                      color: Color(0xFF59579A),
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Wallet',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF59579A),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Main Amount Row with blinking green cursor
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '${AppFormatters.currencySymbol} ',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              Text(
                _displayAmount,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                  letterSpacing: -0.5,
                ),
              ),
              Container(
                width: 2.5,
                height: 28,
                margin: const EdgeInsets.only(left: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Note / Description Pill (Tappable to Edit)
          InkWell(
            onTap: _showEditNoteDialog,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.borderStrong,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.edit_note_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _note,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.edit_outlined,
                    size: 14,
                    color: Color(0xFF9E9E9E),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountChips() {
    return Row(
      children: [
        Text(
          'Dompet',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _accounts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final a = _accounts[i];
                final selected = a.id == _accountId;
                return GestureDetector(
                  onTap: () => setState(() => _accountId = a.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? AppColors.mintSoft : AppColors.cardSurfaceAlt,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.borderStrong,
                        width: 1.1,
                      ),
                    ),
                    child: Text(
                      '${a.emoji} ${a.name}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: selected ? AppColors.primary : AppColors.onSurface,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: List.generate(_categories.length, (index) {
          final cat = _categories[index];
          final bool isSelected = _selectedCategoryIndex == index;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedCategoryIndex = index;
                  _note = cat['label'] as String;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (_isExpense ? AppColors.pastelOrange : AppColors.mintAccentBg)
                      : AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected
                        ? (_isExpense ? const Color(0xFFF0C8BC) : const Color(0xFF9FE1C3))
                        : const Color(0xFFF0DDD0),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      cat['icon'] as IconData,
                      size: 16,
                      color: cat['color'] as Color,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      cat['label'] as String,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                        color: isSelected
                            ? (_isExpense ? AppColors.peachText : AppColors.primary)
                            : AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildNumericKeypad() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cardSurfaceAlt,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.borderSubtle,
          width: 1.2,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Row 1: 1, 2, 3, DEL
          Row(
            children: [
              _buildKey('1'),
              _buildKey('2'),
              _buildKey('3'),
              _buildActionKey(
                icon: Icons.backspace_outlined,
                iconColor: AppColors.expense,
                bgColor: AppColors.peachSoftBorder,
                onTap: () => _onKeyPress('DEL'),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Row 2: 4, 5, 6, C
          Row(
            children: [
              _buildKey('4'),
              _buildKey('5'),
              _buildKey('6'),
              _buildKey('C', isAction: true),
            ],
          ),
          const SizedBox(height: 6),

          // Row 3 & 4: 7, 8, 9, 0, ., 00 + Tall Save Button
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left 3 columns
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    // Row 3 (7, 8, 9)
                    Row(
                      children: [
                        _buildKey('7'),
                        _buildKey('8'),
                        _buildKey('9'),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Row 4 (., 0, 00) or ('000', 0, '00')
                    Row(
                      children: [
                        _buildKey(AppFormatters.isIdr ? '000' : '.'),
                        _buildKey('0'),
                        _buildKey('00'),
                      ],
                    ),
                  ],
                ),
              ),

              // Right column: Tall Save Button
              Expanded(
                flex: 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3.0),
                  child: GestureDetector(
                    onTap: () async {
                      await _saveTransaction();
                    },
                    child: Container(
                      height: 98,
                      decoration: BoxDecoration(
                        color: const Color(0xFF00583A),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00583A).withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: _isSaving
                            ? const [
                                SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.2,
                                  ),
                                ),
                              ]
                            : [
                                const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 22,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  widget.initialTransaction != null ? 'Update' : 'Save',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKey(String label, {bool isAction = false}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3.0),
        child: InkWell(
          onTap: () => _onKeyPress(label),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.cardSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFF0DDD0),
                width: 1,
              ),
            ),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: isAction ? AppColors.peachText : AppColors.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionKey({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3.0),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFF3C6CF),
                width: 1,
              ),
            ),
            child: Center(
              child: Icon(
                icon,
                color: iconColor,
                size: 20,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
