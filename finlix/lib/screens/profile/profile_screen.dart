import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../core/services/backup_service.dart';
import '../../core/database/db_helper.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/budget_period.dart';
import '../../core/utils/formatters.dart';
import '../../models/transaction_model.dart';
import '../../widgets/notification_bell_button.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/l10n/app_strings.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/paw_tap_layer.dart';
import '../../core/utils/haptics.dart';
import '../../widgets/pastel_background.dart';
import '../../widgets/shiba_mascot.dart';
import '../../widgets/reactive_shiba.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onHomeTap;
  final VoidCallback? onProfileTap;
  final void Function(int tabIndex)? onNavigateTab;

  const ProfileScreen({
    super.key,
    this.onHomeTap,
    this.onProfileTap,
    this.onNavigateTab,
  });

  @override
  State<ProfileScreen> createState() => ProfileScreenState();
}

class ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;

  // Profile Information
  String _userName = '';
  String _userHandle = '';
  String _userEmail = '';
  String _currency = 'IDR (Rp)';
  String _selectedTheme = 'warm_peach';
  int _salaryDay = 25;
  double _monthlyBudget = 5000000.0;

  // Toggle Preferences
  bool _isBiometricEnabled = true;
  bool _isBudgetAlertEnabled = true;
  bool _isHapticsEnabled = true;

  // Dynamic Statistics
  int _activePotsCount = 0;
  int _savingsScore = 98;
  int _totalTransactionsCount = 0;
  int _streakDays = 0;
  DateTime? _lastBackupAt;
  bool _hasSafetyCopy = false;


  @override
  void initState() {
    super.initState();
    loadData();
  }

  /// Memuat profil, preferensi, dan statistik dari database SQLite
  Future<void> loadData() async {
    setState(() => _isLoading = true);
    try {
      final profile = await DbHelper.instance.getUserProfile();
      final budget = await DbHelper.instance.getMonthlyBudget();
      final potsCount = await DbHelper.instance.getSavingsGoalsCount();
      final allTx = await DbHelper.instance.getAllTransactions();
      final lastBackupStr = await DbHelper.instance.getSetting('last_backup_at');
      final hasSafetyCopy = await BackupService.instance.hasSafetyCopy();

      // Hitung pengeluaran bulan ini untuk skor budget
      final now = DateTime.now();
      double thisMonthExpense = 0;
      final period = BudgetPeriod.current(
        now,
        int.tryParse(profile['salary_day'] ?? '25') ?? 25,
      );
      for (final tx in allTx) {
        if (period.contains(tx.date) && tx.type == TransactionType.expense) {
          thisMonthExpense += tx.amount;
        }
      }

      // Streak: jumlah hari berturut-turut yang memiliki catatan transaksi
      // (berakhir hari ini, atau kemarin bila hari ini belum mencatat).
      final loggedDays = allTx
          .map((t) => DateTime(t.date.year, t.date.month, t.date.day))
          .toSet();
      var cursor = DateTime(now.year, now.month, now.day);
      if (!loggedDays.contains(cursor)) {
        cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
      }
      int streak = 0;
      while (loggedDays.contains(cursor)) {
        streak++;
        cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
      }

      int score = 98;
      if (budget > 0) {
        final ratio = (thisMonthExpense / budget);
        if (ratio <= 0.5) {
          score = 98;
        } else if (ratio <= 0.8) {
          score = 88;
        } else if (ratio <= 1.0) {
          score = 72;
        } else {
          score = ((1.0 - (ratio - 1.0)) * 50).toInt().clamp(10, 60);
        }
      }

      NotificationService.instance.refreshUnreadCount();

      if (mounted) {
        setState(() {
          _userName = profile['user_name'] ?? '';
          _userHandle = profile['user_handle'] ?? '';
          _userEmail = profile['user_email'] ?? '';
          _currency = profile['currency'] ?? 'IDR (Rp)';
          _selectedTheme = AppTheme.themeNotifier.value;
          _salaryDay = int.tryParse(profile['salary_day'] ?? '25') ?? 25;
          _isBiometricEnabled = profile['biometric_enabled'] != 'false';
          _isBudgetAlertEnabled = profile['budget_alert_enabled'] != 'false';
          _isHapticsEnabled = profile['haptics_enabled'] != 'false';
          _monthlyBudget = budget;
          _activePotsCount = potsCount;
          _savingsScore = score;
          _totalTransactionsCount = allTx.length;
          _streakDays = streak;
          _lastBackupAt = DateTime.tryParse(lastBackupStr ?? '');
          _hasSafetyCopy = hasSafetyCopy;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- Modal Edit Profil (Nama, Handle, Email) ---
  void _showEditProfileDialog() {
    final nameCtrl = TextEditingController(text: _userName);
    final handleCtrl = TextEditingController(text: _userHandle);
    final emailCtrl = TextEditingController(text: _userEmail);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            Icon(Icons.edit_note_rounded, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(
              'Edit Profil Pengguna',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Nama Lengkap',
                  filled: true,
                  fillColor: AppColors.cardSurface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.borderSubtle),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: handleCtrl,
                decoration: InputDecoration(
                  labelText: 'Username / Handle',
                  filled: true,
                  fillColor: AppColors.cardSurface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.borderSubtle),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email',
                  filled: true,
                  fillColor: AppColors.cardSurface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.borderSubtle),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              final newName = nameCtrl.text.trim();
              final newHandle = handleCtrl.text.trim();
              final newEmail = emailCtrl.text.trim();

              if (newName.isNotEmpty) {
                final messenger = ScaffoldMessenger.of(context);
                await DbHelper.instance.setSetting('user_name', newName);
                if (newHandle.isNotEmpty) {
                  await DbHelper.instance.setSetting('user_handle', newHandle);
                }
                if (newEmail.isNotEmpty) {
                  await DbHelper.instance.setSetting('user_email', newEmail);
                }
                await loadData();
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Profil berhasil diperbarui!'),
                      backgroundColor: AppColors.primary,
                    ),
                  );
                }
              }
            },
            child: const Text('Simpan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // --- Modal Atur Batas Anggaran Bulanan ---
  void _showMonthlyBudgetBottomSheet() {
    final controller = TextEditingController(text: _monthlyBudget.toStringAsFixed(0));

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
                    'Tetapkan batas limit belanja bulanan. FinLix akan memberikan indikator visual saat mendekati batas ini.',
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
                            : [500.0, 1000.0, 1500.0, 2000.0, 3000.0, 5000.0])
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
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                                content: Text('Batas anggaran bulanan berhasil disimpan: ${AppFormatters.formatCurrency(parsed)}!'),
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

  // --- Modal Pemilih Tema Tampilan ---
  void _showLanguagePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        Widget option(String code, String label) {
          final selected = AppStrings.language == code;
          return ListTile(
            title: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            trailing: selected
                ? Icon(Icons.check_circle_rounded, color: AppColors.accent)
                : null,
            onTap: () async {
              await AppStrings.setLanguage(code);
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) setState(() {});
            },
          );
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Text(
                AppStrings.t('common.language'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              option('id', 'Bahasa Indonesia'),
              option('en', 'English'),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  void _showThemePicker() {
    final themes = [
      {
        'code': 'warm_peach',
        'title': 'Warm Peach (Terang)',
        'desc': 'Nuansa hangat krem & peach alami untuk kenyamanan mata (Bawaan)',
        'color': const Color(0xFFFFB5A2),
        'bg': AppColors.peachAccentBg,
        'icon': Icons.light_mode_rounded,
      },
      {
        'code': 'dark',
        'title': 'Tema Gelap (Dark Mode)',
        'desc': 'Nuansa gelap elegan yang hemat daya dan ramah di malam hari',
        'color': const Color(0xFF38B281),
        'bg': const Color(0xFF1E2421),
        'icon': Icons.dark_mode_rounded,
      },
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.75,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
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
              Text(
                'Pilih Tema Tampilan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Sesuaikan nuansa visual antarmuka FinLix dengan kenyamanan pandangan Anda.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 18),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const ClampingScrollPhysics(),
                  itemCount: themes.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = themes[index];
                    final code = item['code'] as String;
                    final title = item['title'] as String;
                    final desc = item['desc'] as String;
                    final color = item['color'] as Color;
                    final bg = item['bg'] as Color;
                    final icon = item['icon'] as IconData;
                    final isSelected = _selectedTheme == code;

                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          if (ctx.mounted) Navigator.pop(ctx);
                          await AppTheme.setTheme(code);
                          if (mounted) {
                            setState(() {
                              _selectedTheme = code;
                            });
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text('Tema $title aktif!'),
                                duration: const Duration(seconds: 2),
                                backgroundColor: AppColors.primary,
                              ),
                            );
                          }
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.cardSurface : AppColors.cardSurfaceAlt,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected ? AppColors.primary : AppColors.borderStrong,
                              width: isSelected ? 1.8 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: bg,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: color, width: 1.5),
                                ),
                                child: Icon(icon, size: 20, color: color),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                        color: isSelected ? AppColors.primary : AppColors.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      desc,
                                      style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelected)
                                Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 22),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Modal Pemilih Mata Uang Utama ---
  void _showCurrencyPicker() {
    final currencies = [
      {'code': 'IDR (Rp)', 'desc': 'Rupiah Indonesia (Default)'},
      {'code': 'USD (\$)', 'desc': 'Dolar Amerika Serikat'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.75,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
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
              Text(
                'Pilih Mata Uang Utama',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Mata uang default yang digunakan untuk menampilkan laporan saldo dan transaksi.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  itemCount: currencies.length,
                  separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFEFE6DD)),
                  itemBuilder: (context, index) {
                    final curr = currencies[index];
                    final isSelected = _currency == curr['code'];
                    return Material(
                      color: Colors.transparent,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        leading: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.mintAccentBg : AppColors.cardSurface,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.monetization_on_outlined,
                            color: isSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                            size: 22,
                          ),
                        ),
                        title: Text(
                          curr['code']!,
                          style: TextStyle(
                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                            color: isSelected ? AppColors.primary : AppColors.onSurface,
                          ),
                        ),
                        subtitle: Text(
                          curr['desc']!,
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                        trailing: isSelected
                            ? Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 24)
                            : null,
                        onTap: () async {
                          final selectedCode = curr['code']!;
                          if (ctx.mounted) Navigator.pop(ctx);
                          await _changeCurrency(selectedCode);
                        },
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  /// Mengganti mata uang utama sekaligus mengonversi seluruh nominal
  /// (transaksi, kantong tabungan, anggaran) memakai kurs yang dikonfirmasi.
  Future<void> _changeCurrency(String selectedCode) async {
    if (selectedCode == _currency) return;
    final toUsd = selectedCode.contains('USD');
    final savedRate = await DbHelper.instance.getUsdIdrRate();
    if (!mounted) return;
    final rateCtrl = TextEditingController(text: savedRate.toStringAsFixed(0));

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Konversi Mata Uang',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Seluruh nominal (transaksi, kantong tabungan, dan anggaran) akan dikonversi dari $_currency ke $selectedCode.',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.35),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: rateCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Kurs: 1 USD = Rp',
                filled: true,
                fillColor: AppColors.cardSurfaceAlt,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Hasil dibulatkan, jadi bolak-balik mengganti mata uang bisa menimbulkan selisih kecil.',
              style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Batal', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Konversi'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final rate = double.tryParse(rateCtrl.text.trim());
    if (rate == null || rate <= 0) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Kurs tidak valid, mata uang tidak diubah')),
      );
      return;
    }

    final factor = toUsd ? 1 / rate : rate;
    await DbHelper.instance.convertAllAmounts(factor, toUsd ? 2 : 0);
    await DbHelper.instance.setUsdIdrRate(rate);
    AppFormatters.setCurrency(selectedCode);
    await DbHelper.instance.setSetting('currency', selectedCode);
    await loadData();
    if (mounted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Mata uang diubah ke $selectedCode dan seluruh nominal dikonversi'),
          backgroundColor: AppColors.primary,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  // --- Modal Pemilih Tanggal Gajian / Awal Periode ---
  void _showSalaryDayPicker() {
    final days = [1, 5, 10, 15, 20, 25, 28, 30];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.75,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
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
                Text(
                  'Awal Periode / Tanggal Gajian',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Siklus perhitungan anggaran bulanan akan di-reset pada tanggal yang Anda tentukan.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: days.map((day) {
                    final isSelected = _salaryDay == day;
                    return ChoiceChip(
                      label: Text('Tanggal $day'),
                      selected: isSelected,
                      selectedColor: AppColors.mintAccentBg,
                      backgroundColor: AppColors.cardSurface,
                      labelStyle: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? AppColors.primary : AppColors.onSurface,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isSelected ? AppColors.primary : AppColors.borderStrong,
                        ),
                      ),
                      onSelected: (selected) async {
                        if (selected) {
                          final messenger = ScaffoldMessenger.of(context);
                          await DbHelper.instance.setSetting('salary_day', day.toString());
                          await loadData();
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text('Siklus gajian diatur ke tanggal $day tiap bulan.'),
                                backgroundColor: AppColors.primary,
                              ),
                            );
                          }
                        }
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- Modal Ganti PIN Keamanan ---
  void _showChangePinDialog() {
    final pinCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            Icon(Icons.lock_outline_rounded, color: AppColors.primary),
            const SizedBox(width: 8),
            const Text(
              'Ganti PIN Keamanan',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Masukkan 6 angka PIN baru untuk memproteksi dompet FinLix Anda saat dibuka:',
              style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: pinCtrl,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.pin_rounded, color: AppColors.primary),
                labelText: 'PIN 6 Digit',
                filled: true,
                fillColor: AppColors.cardSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: AppColors.borderSubtle),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              if (pinCtrl.text.trim().length == 6) {
                final messenger = ScaffoldMessenger.of(context);
                await DbHelper.instance.setSetting('user_pin', pinCtrl.text.trim());
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('PIN keamanan 6 digit berhasil diaktifkan!'),
                      backgroundColor: AppColors.primary,
                    ),
                  );
                }
              }
            },
            child: const Text('Simpan PIN', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // --- Modal Backup & Ekspor Data ---
  void _showExportDataModal() {
    final lastBackupText = _lastBackupAt == null
        ? 'Belum pernah'
        : DateFormat('d MMM yyyy, HH:mm').format(_lastBackupAt!);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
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
                  children: [
                    Icon(Icons.file_download_outlined, color: AppColors.primary, size: 24),
                    const SizedBox(width: 8),
                    Text(
                      'Backup & Ekspor Data',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Data hanya tersimpan di HP ini. Simpan file backup secara rutin dan pindahkan ke tempat lain (Drive, laptop) agar aman bila HP rusak atau hilang.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textMuted, height: 1.3),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Column(
                    children: [
                      _buildBackupInfoRow('Total transaksi', '$_totalTransactionsCount data'),
                      const SizedBox(height: 6),
                      _buildBackupInfoRow('Kantong tabungan', '$_activePotsCount kantong'),
                      const SizedBox(height: 6),
                      _buildBackupInfoRow('Backup terakhir', lastBackupText),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    icon: const Icon(Icons.save_alt_rounded, size: 20),
                    label: const Text(
                      'Simpan Backup (JSON)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onPressed: () => _runBackup(ctx),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.onSurface,
                      side: BorderSide(color: AppColors.borderStrong),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    icon: const Icon(Icons.restore_rounded, size: 20),
                    label: const Text(
                      'Pulihkan dari Backup',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onPressed: () => _runRestore(ctx),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.onSurface,
                      side: BorderSide(color: AppColors.borderStrong),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    icon: const Icon(Icons.table_chart_outlined, size: 20),
                    label: const Text(
                      'Ekspor Transaksi (CSV)',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onPressed: () => _runCsvExport(ctx),
                  ),
                ),
                if (_hasSafetyCopy) ...[
                  const SizedBox(height: 6),
                  Center(
                    child: TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: AppColors.expense),
                      icon: const Icon(Icons.undo_rounded, size: 18),
                      label: const Text('Batalkan Pemulihan Terakhir'),
                      onPressed: () => _runUndoRestore(ctx),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackupInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
        Text(
          value,
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.onSurface),
        ),
      ],
    );
  }

  void _showResultSnack(ScaffoldMessengerState messenger, String message, {bool isError = false}) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.expense : AppColors.primary,
      ),
    );
  }

  Future<void> _runBackup(BuildContext sheetCtx) async {
    Navigator.pop(sheetCtx);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final saved = await BackupService.instance.saveBackupFile();
      if (!saved) return;
      if (mounted) await loadData();
      _showResultSnack(messenger, 'Backup berhasil disimpan');
    } catch (e) {
      _showResultSnack(messenger, 'Gagal menyimpan backup: $e', isError: true);
    }
  }

  Future<void> _runCsvExport(BuildContext sheetCtx) async {
    Navigator.pop(sheetCtx);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final saved = await BackupService.instance.saveTransactionsCsv();
      if (saved) _showResultSnack(messenger, 'File CSV berhasil disimpan');
    } catch (e) {
      _showResultSnack(messenger, 'Gagal mengekspor CSV: $e', isError: true);
    }
  }

  Future<void> _runRestore(BuildContext sheetCtx) async {
    Navigator.pop(sheetCtx);
    final messenger = ScaffoldMessenger.of(context);

    BackupPreview? preview;
    try {
      preview = await BackupService.instance.pickBackupFile();
    } catch (e) {
      _showResultSnack(messenger, '$e', isError: true);
      return;
    }
    if (preview == null || !mounted) return;
    final backup = preview;

    final exportedText = backup.exportedAt == null
        ? 'tidak diketahui'
        : DateFormat('d MMM yyyy, HH:mm').format(backup.exportedAt!);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Pulihkan Backup?',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        content: Text(
          'Backup tanggal $exportedText berisi ${backup.transactionCount} transaksi dan ${backup.goalCount} kantong tabungan.\n\n'
          'SEMUA data di aplikasi saat ini akan diganti dengan isi backup ini. '
          'Data saat ini disimpan sementara, jadi pemulihan masih bisa dibatalkan lewat menu Backup.',
          style: TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.35),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Batal', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.expense,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Pulihkan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await BackupService.instance.restore(backup);
      if (mounted) await loadData();
      _showResultSnack(messenger, 'Data berhasil dipulihkan dari backup');
    } catch (e) {
      _showResultSnack(messenger, '$e', isError: true);
    }
  }

  Future<void> _runUndoRestore(BuildContext sheetCtx) async {
    Navigator.pop(sheetCtx);
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Batalkan Pemulihan?',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        content: Text(
          'Data akan dikembalikan ke kondisi sebelum pemulihan backup terakhir.',
          style: TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.35),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Batal', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.expense,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Kembalikan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await BackupService.instance.undoLastRestore();
      if (mounted) await loadData();
      _showResultSnack(messenger, 'Data dikembalikan ke kondisi sebelum pemulihan');
    } catch (e) {
      _showResultSnack(messenger, '$e', isError: true);
    }
  }

  // --- Modal FAQ & Panduan ---
  void _showFaqModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.65,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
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
              children: [
                Icon(Icons.help_outline_rounded, color: AppColors.primary),
                SizedBox(width: 8),
                Text(
                  'Pusat Bantuan & FAQ',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                children: const [
                  _FaqTile(
                    question: 'Bagaimana cara mengatur batas anggaran bulanan?',
                    answer: 'Buka tab Profile > Pengaturan Finansial > Batas Anggaran Bulanan. Pilih nominal cepat atau ketik target budget bulanan yang Anda inginkan.',
                  ),
                  _FaqTile(
                    question: 'Apakah data FinLix aman?',
                    answer: 'Sangat aman! FinLix menggunakan pendekatan Offline-First dengan database SQLite lokal. Tidak ada data pribadi atau nominal saldo Anda yang dikirim ke server luar.',
                  ),
                  _FaqTile(
                    question: 'Bagaimana cara kerja Kantong (Pots)?',
                    answer: 'Kantong memungkinkan Anda menyisihkan dana untuk tujuan khusus (misal liburan atau dana darurat) terpisah dari saldo harian.',
                  ),
                  _FaqTile(
                    question: 'Apakah saya bisa mengubah tanggal siklus gajian?',
                    answer: 'Bisa! Buka opsi "Awal Periode / Gajian" di profil Anda, lalu tentukan tanggal gajian Anda untuk me-reset grafik bulanan secara otomatis.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Modal Privasi ---
  void _showPrivacyModal() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            Icon(Icons.shield_outlined, color: AppColors.primary),
            const SizedBox(width: 8),
            const Text('Kebijakan Privasi', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
          ],
        ),
        content: Text(
          'FinLix dibangun dengan prinsip Privasi Mutlak (Zero-Knowledge / Offline-First). Seluruh data keuangan, transaksi, dan target kantong disimpan secara eksklusif pada penyimpanan lokal perangkat Anda via SQLite.\n\nKami tidak melacak riwayat transaksi Anda atau menjual data kepada pihak ketiga.',
          style: TextStyle(fontSize: 13, height: 1.4, color: AppColors.onSurfaceVariant),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Mengerti', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // --- Modal Konfirmasi Reset Seluruh Data Akun ---
  void _showResetAccountDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: const [
            Icon(Icons.restart_alt_rounded, color: Color(0xFFC05621)),
            SizedBox(width: 8),
            Text('Reset Semua Data?', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
          ],
        ),
        content: Text(
          'Tindakan ini akan menghapus seluruh catatan transaksi, kantong tabungan impian, dan mengembalikan setelan aplikasi ke kondisi awal seperti baru diinstal.\n\nApakah Anda yakin ingin melanjutkan?',
          style: TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.35),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.expense,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              Navigator.pop(ctx);
              await DbHelper.instance.resetAllData();
              AppFormatters.setCurrency('IDR (Rp)');
              await AppTheme.setTheme('warm_peach');
              setState(() => _selectedTheme = 'warm_peach');
              await loadData();
              if (mounted) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text('Seluruh data akun berhasil di-reset ke kondisi awal!'),
                    backgroundColor: AppColors.primary,
                  ),
                );
              }
            },
            child: const Text('Ya, Reset Data', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // --- Modal Konfirmasi Keluar / Reset ---
  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            Icon(Icons.logout_rounded, color: AppColors.expense),
            SizedBox(width: 8),
            Text('Keluar Akun FinLix?', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
          ],
        ),
        content: Text(
          'Sesi profil aktif Anda akan ditutup. Tenang saja, semua catatan transaksi dan tabungan SQLite tetap aman tersimpan di perangkat ini.',
          style: TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.3),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.expense,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Berhasil keluar dari akun lokal.'),
                  backgroundColor: AppColors.expense,
                ),
              );
            },
            child: const Text('Keluar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                AppStrings.t('nav.profile'),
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
          const SizedBox(width: 16),
        ],
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : RefreshIndicator(
              onRefresh: loadData,
              color: AppColors.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // User Profile Card (Interactive)
                      _buildUserProfileCard(),
                      const SizedBox(height: 12),

                      // Membership Banner Card
                      _buildMembershipBanner(),
                      const SizedBox(height: 20),

                      // Section 1: AKUN & KEAMANAN
                      _buildSectionTitle('AKUN & KEAMANAN'),
                      const SizedBox(height: 8),
                      _buildGroupCard([
                        _buildSettingsTile(
                          icon: Icons.mail_outline_rounded,
                          title: 'Email Terdaftar',
                          subtitle: _userEmail,
                          onTap: _showEditProfileDialog,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.mintAccentBg,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Terverifikasi',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textFaint),
                            ],
                          ),
                        ),
                        _buildSwitchTile(
                          icon: Icons.fingerprint_rounded,
                          title: 'Kunci Biometrik / Face ID',
                          subtitle: 'Amankan dompet saat dibuka',
                          value: _isBiometricEnabled,
                          onChanged: (val) async {
                            setState(() => _isBiometricEnabled = val);
                            await DbHelper.instance.setSetting('biometric_enabled', val.toString());
                          },
                        ),
                        _buildSettingsTile(
                          icon: Icons.password_rounded,
                          title: 'Ganti PIN FinLix',
                          subtitle: '6 digit keamanan transaksi',
                          onTap: _showChangePinDialog,
                          trailing: Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textFaint),
                        ),
                      ]),
                      const SizedBox(height: 20),

                      // Section 2: PENGATURAN FINANSIAL
                      _buildSectionTitle('PENGATURAN FINANSIAL'),
                      const SizedBox(height: 8),
                      _buildGroupCard([
                        // Batas Anggaran Bulanan
                        _buildSettingsTile(
                          icon: Icons.savings_outlined,
                          title: 'Batas Anggaran Bulanan',
                          subtitle: 'Target maksimal belanja per bulan',
                          onTap: _showMonthlyBudgetBottomSheet,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                AppFormatters.formatCurrency(_monthlyBudget),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textFaint),
                            ],
                          ),
                        ),
                        // Mata Uang Utama
                        _buildSettingsTile(
                          icon: Icons.payments_outlined,
                          title: 'Mata Uang Utama',
                          subtitle: 'Format penulisan saldo',
                          onTap: _showCurrencyPicker,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _currency,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.onSurface,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textFaint),
                            ],
                          ),
                        ),
                        // Awal Periode / Gajian
                        _buildSettingsTile(
                          icon: Icons.calendar_month_outlined,
                          title: 'Awal Periode / Gajian',
                          subtitle: 'Reset anggaran bulanan',
                          onTap: _showSalaryDayPicker,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Tgl $_salaryDay Tiap\nBulan',
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.onSurface,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textFaint),
                            ],
                          ),
                        ),
                        _buildSwitchTile(
                          icon: Icons.notifications_active_outlined,
                          title: 'Peringatan Budget 80%',
                          subtitle: 'Notif santai saat mendekati batas',
                          value: _isBudgetAlertEnabled,
                          onChanged: (val) async {
                            setState(() => _isBudgetAlertEnabled = val);
                            await DbHelper.instance.setSetting('budget_alert_enabled', val.toString());
                          },
                        ),
                      ]),
                      const SizedBox(height: 20),

                      // Section 3: KUSTOMISASI & TAMPILAN
                      _buildSectionTitle('KUSTOMISASI & TAMPILAN'),
                      const SizedBox(height: 8),
                      _buildGroupCard([
                        _buildSettingsTile(
                          icon: Icons.palette_outlined,
                          title: 'Tema Aplikasi',
                          subtitle: 'Nuansa visual antarmuka',
                          onTap: _showThemePicker,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _selectedTheme == 'dark'
                                      ? const Color(0xFF232B27)
                                      : AppColors.peachAccentBg,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _selectedTheme == 'dark'
                                        ? const Color(0xFF35403A)
                                        : AppColors.peachAccentBorder,
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: _selectedTheme == 'dark'
                                            ? const Color(0xFF38B281)
                                            : const Color(0xFFFFB5A2),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _selectedTheme == 'dark' ? 'Tema\nGelap' : 'Warm\nPeach',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: _selectedTheme == 'dark'
                                            ? const Color(0xFFF0F4F2)
                                            : AppColors.onSurface,
                                        height: 1.1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textFaint),
                            ],
                          ),
                        ),
                        _buildSettingsTile(
                          icon: Icons.translate_rounded,
                          title: AppStrings.t('common.language'),
                          subtitle: 'Bahasa Indonesia / English',
                          onTap: _showLanguagePicker,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                AppStrings.language == 'en' ? 'English' : 'Indonesia',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSurface,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textFaint),
                            ],
                          ),
                        ),
                        _buildSwitchTile(
                          icon: Icons.battery_saver_rounded,
                          title: AppStrings.t('profile.battery_saver'),
                          subtitle: AppStrings.t('profile.battery_saver_sub'),
                          value: !GlassCard.blurEnabled,
                          onChanged: (val) async {
                            GlassCard.blurEnabled = !val;
                            setState(() {});
                            await DbHelper.instance.setSetting('battery_saver', val.toString());
                          },
                        ),
                        _buildSwitchTile(
                          icon: Icons.pets_rounded,
                          title: AppStrings.t('profile.paw_effect'),
                          subtitle: AppStrings.t('profile.paw_effect_sub'),
                          value: PawTapLayer.enabled,
                          onChanged: (val) async {
                            PawTapLayer.enabled = val;
                            setState(() {});
                            await DbHelper.instance.setSetting('paw_effect', val.toString());
                          },
                        ),
                        _buildSwitchTile(
                          icon: Icons.vibration_rounded,
                          title: 'Sentuhan Haptik & Suara',
                          subtitle: 'Sensasi klik koin kerikil',
                          value: _isHapticsEnabled,
                          onChanged: (val) async {
                            setState(() => _isHapticsEnabled = val);
                            Haptics.enabled = val;
                            await DbHelper.instance.setSetting('haptics_enabled', val.toString());
                          },
                        ),
                      ]),
                      const SizedBox(height: 20),

                      // Section 4: DATA & BANTUAN
                      _buildSectionTitle('DATA & BANTUAN'),
                      const SizedBox(height: 8),
                      _buildGroupCard([
                        _buildSettingsTile(
                          icon: Icons.file_download_outlined,
                          title: 'Backup & Ekspor Data',
                          subtitle: 'Simpan, pulihkan & ekspor data',
                          onTap: _showExportDataModal,
                          trailing: Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textFaint),
                        ),
                        _buildSettingsTile(
                          icon: Icons.help_outline_rounded,
                          title: 'Pusat Bantuan & FAQ',
                          subtitle: 'Panduan penggunaan & tips hemat',
                          onTap: _showFaqModal,
                          trailing: Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textFaint),
                        ),
                        _buildSettingsTile(
                          icon: Icons.shield_outlined,
                          title: 'Kebijakan Privasi',
                          subtitle: 'Data tersimpan offline di HP ini',
                          onTap: _showPrivacyModal,
                          trailing: Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textFaint),
                        ),
                      ]),
                      const SizedBox(height: 22),

                      // Reset Data Akun Button
                      InkWell(
                        onTap: _showResetAccountDialog,
                        borderRadius: BorderRadius.circular(20),
                        child: _buildResetButton(),
                      ),
                      const SizedBox(height: 12),

                      // Keluar Akun Button
                      InkWell(
                        onTap: _showLogoutDialog,
                        borderRadius: BorderRadius.circular(20),
                        child: _buildLogoutButton(),
                      ),
                      const SizedBox(height: 16),

                      // Version & Footer Text
                      _buildFooterInfo(),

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

  Widget _buildUserProfileCard() {
    final paws = _streakDays.clamp(0, 7);
    return GlassCard(
      radius: 26,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.isDark
                        ? const Color(0x33FFFFFF)
                        : Colors.white,
                    width: 2.5,
                  ),
                ),
                child: const ClipOval(
                  child: ShibaMascot(pose: ShibaPose.avatar, size: 58),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _userHandle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: _showEditProfileDialog,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.edit_outlined,
                    color: AppColors.accentOnSoft,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Streak jejak kaki (7 hari terakhir)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.accentSoft.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                if (_streakDays >= 7) ...[
                  const ReactiveShiba(pose: ShibaPose.celebrate, size: 40),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    AppStrings.t('profile.streak',
                        args: {'n': '$_streakDays'}),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
                for (var i = 0; i < 7; i++)
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Icon(
                      Icons.pets_rounded,
                      size: 17,
                      color: i < paws
                          ? AppColors.accent
                          : AppColors.borderStrong,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: _buildStatBox(
                  value: '$_activePotsCount',
                  label: AppStrings.t('profile.pots'),
                  valueColor: AppColors.onSurface,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatBox(
                  value: '$_totalTransactionsCount',
                  label: AppStrings.t('profile.transactions'),
                  valueColor: AppColors.onSurface,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatBox(
                  value: '$_savingsScore%',
                  label: AppStrings.t('profile.score'),
                  valueColor: AppColors.income,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatBox({
    required String value,
    required String label,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.cardSurface.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.borderStrong,
          width: 0.8,
        ),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMembershipBanner() {
    return GlassCard(
      blur: false,
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.star_rounded,
              color: Color(0xFFE2A03F),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FinLix Plus Aktif',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Auto-kategorisasi & database offline SQLite',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: AppColors.textFaint,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
        color: AppColors.textMuted,
      ),
    );
  }

  Widget _buildGroupCard(List<Widget> items) {
    return GlassCard(
      blur: false,
      radius: 22,
      padding: EdgeInsets.zero,
      child: Column(
        children: List.generate(items.length, (index) {
          final bool isLast = index == items.length - 1;
          return Column(
            children: [
              items[index],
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
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget trailing,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  color: AppColors.accentOnSoft,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              trailing,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              color: AppColors.accentOnSoft,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => onChanged(!value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 46,
              height: 26,
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                color: value ? AppColors.accent : AppColors.borderStrong,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Align(
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 21,
                  height: 21,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.peachSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFFFCCD0),
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.logout_rounded,
            color: AppColors.expense,
            size: 20,
          ),
          SizedBox(width: 8),
          Text(
            'Keluar Akun',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.expense,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResetButton() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4EC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFFFDEC9),
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(
            Icons.restart_alt_rounded,
            color: Color(0xFFC05621),
            size: 20,
          ),
          SizedBox(width: 8),
          Text(
            'Reset Data Akun',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFFC05621),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooterInfo() {
    return Center(
      child: Column(
        children: [
          Text(
            'FinLix v2.4.0 (Flutter Release)',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.textFaint,
            ),
          ),
          SizedBox(height: 3),
          Text(
            'Dibuat dengan rasa tenang untuk finansialmu',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textFaint,
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  final String question;
  final String answer;

  const _FaqTile({required this.question, required this.answer});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            answer,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.onSurfaceVariant,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
