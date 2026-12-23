import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../core/database/db_helper.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/account_model.dart';
import '../../core/l10n/app_strings.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/pastel_background.dart';
import '../../widgets/reactive_shiba.dart';

/// Kelola dompet: saldo tiap dompet, tambah/ubah/hapus, dan transfer antar dompet.
class WalletsScreen extends StatefulWidget {
  const WalletsScreen({super.key});

  @override
  State<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends State<WalletsScreen> {
  static const List<String> _emojiChoices = [
    '👛', '💵', '🏦', '💳', '📱', '🪙', '🏠', '🎯',
  ];

  List<AccountModel> _accounts = [];
  Map<int, double> _balances = {};
  List<TransferModel> _transfers = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final accounts = await DbHelper.instance.getAccounts();
    final balances = await DbHelper.instance.getAccountBalances();
    final transfers = await DbHelper.instance.getTransfers();
    if (!mounted) return;
    setState(() {
      _accounts = accounts;
      _balances = balances;
      _transfers = transfers;
      _loading = false;
    });
  }

  double get _total => _balances.values.fold(0.0, (a, b) => a + b);

  String _nameOf(int id) {
    for (final a in _accounts) {
      if (a.id == id) return a.name;
    }
    return AppStrings.pick('Dompet #$id', 'Wallet #$id');
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? AppColors.expense : AppColors.primary,
      ),
    );
  }

  /// Teks angka -> double. IDR hanya angka bulat, USD boleh 2 desimal.
  double? _parseAmount(String text) {
    final v = double.tryParse(text.trim());
    if (v == null || v.isNaN || v.isInfinite || v < 0) return null;
    return v;
  }

  List<TextInputFormatter> get _amountFormatters => [
        AppFormatters.isIdr
            ? FilteringTextInputFormatter.digitsOnly
            : FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
      ];

  InputDecoration _fieldDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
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
    );
  }

  // ---------------------------------------------------------------------------
  // Tambah / ubah dompet
  // ---------------------------------------------------------------------------

  Future<void> _showAccountDialog({AccountModel? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final balCtrl = TextEditingController(
      text: existing == null
          ? ''
          : (AppFormatters.isIdr
              ? existing.openingBalance.round().toString()
              : existing.openingBalance.toStringAsFixed(2)),
    );
    String emoji = existing?.emoji ?? _emojiChoices.first;
    String? error;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          backgroundColor: AppColors.background,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            existing == null ? AppStrings.pick('Tambah Dompet', 'Add wallet') : AppStrings.pick('Ubah Dompet', 'Edit wallet'),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _emojiChoices.map((e) {
                    final selected = e == emoji;
                    return GestureDetector(
                      onTap: () => setLocal(() => emoji = e),
                      child: Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected ? AppColors.mintSoft : AppColors.cardSurfaceAlt,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected ? AppColors.primary : AppColors.borderStrong,
                          ),
                        ),
                        child: Text(e, style: const TextStyle(fontSize: 20)),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  maxLength: 24,
                  decoration: _fieldDecoration(AppStrings.pick('Nama dompet', 'Wallet name'), hint: AppStrings.pick('mis. Tunai, BCA, GoPay', 'e.g. Cash, bank, e-wallet')),
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: balCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: _amountFormatters,
                  decoration: _fieldDecoration(
                    AppStrings.pick('Saldo awal', 'Starting balance'),
                    hint: AppStrings.pick('Saldo dompet sebelum dicatat di aplikasi', 'Balance before you started tracking'),
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!, style: TextStyle(color: AppColors.expense, fontSize: 12)),
                ],
              ],
            ),
          ),
          actions: [
            if (existing != null)
              TextButton(
                onPressed: () async {
                  try {
                    await DbHelper.instance.deleteAccount(existing.id!);
                    if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                    await _load();
                    _snack(AppStrings.pick('Dompet dihapus', 'Wallet deleted'));
                  } on StateError catch (e) {
                    setLocal(() => error = e.message);
                  }
                },
                child: Text(AppStrings.pick('Hapus', 'Delete'), style: TextStyle(color: AppColors.expense)),
              ),
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text(AppStrings.pick('Batal', 'Cancel'), style: TextStyle(color: AppColors.textMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                final name = nameCtrl.text.trim();
                final opening = balCtrl.text.trim().isEmpty ? 0.0 : _parseAmount(balCtrl.text);
                if (name.isEmpty) {
                  setLocal(() => error = AppStrings.pick('Nama dompet wajib diisi.', 'Enter a wallet name.'));
                  return;
                }
                if (opening == null) {
                  setLocal(() => error = AppStrings.pick('Saldo awal tidak valid.', 'Invalid starting balance.'));
                  return;
                }
                final dup = _accounts.any(
                  (a) => a.id != existing?.id && a.name.toLowerCase() == name.toLowerCase(),
                );
                if (dup) {
                  setLocal(() => error = AppStrings.pick('Nama dompet sudah dipakai.', 'That name is already used.'));
                  return;
                }
                if (existing == null) {
                  await DbHelper.instance.insertAccount(
                    AccountModel(name: name, emoji: emoji, openingBalance: opening),
                  );
                } else {
                  await DbHelper.instance.updateAccount(
                    existing.copyWith(name: name, emoji: emoji, openingBalance: opening),
                  );
                }
                if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                await _load();
              },
              child: Text(AppStrings.pick('Simpan', 'Save'), style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Transfer
  // ---------------------------------------------------------------------------

  Future<void> _showTransferDialog() async {
    if (_accounts.length < 2) return;
    int from = _accounts[0].id!;
    int to = _accounts[1].id!;
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String? error;

    Widget picker(String label, int value, void Function(int) onChanged) {
      return Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(label, style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          ),
          Expanded(
            child: DropdownButton<int>(
              isExpanded: true,
              value: value,
              dropdownColor: AppColors.cardSurface,
              items: _accounts
                  .map((a) => DropdownMenuItem<int>(
                        value: a.id,
                        child: Text('${a.emoji} ${a.name}'),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
        ],
      );
    }

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          backgroundColor: AppColors.background,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            AppStrings.pick('Transfer Antar Dompet', 'Transfer between wallets'),
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                picker(AppStrings.pick('Dari', 'From'), from, (v) => setLocal(() => from = v)),
                picker('Ke', to, (v) => setLocal(() => to = v)),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: _amountFormatters,
                  decoration: _fieldDecoration(AppStrings.pick('Nominal', 'Amount')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: _fieldDecoration(AppStrings.pick('Catatan (opsional)', 'Note (optional)')),
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.pick('Transfer tidak dihitung sebagai pemasukan atau pengeluaran.', 'Transfers do not count as income or spending.'),
                  style: TextStyle(color: AppColors.textMuted, fontSize: 11.5),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!, style: TextStyle(color: AppColors.expense, fontSize: 12)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text(AppStrings.pick('Batal', 'Cancel'), style: TextStyle(color: AppColors.textMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                final amount = _parseAmount(amountCtrl.text);
                if (from == to) {
                  setLocal(() => error = AppStrings.pick('Dompet asal dan tujuan harus berbeda.', 'Choose two different wallets.'));
                  return;
                }
                if (amount == null || amount <= 0) {
                  setLocal(() => error = AppStrings.pick('Masukkan nominal yang valid.', 'Enter a valid amount.'));
                  return;
                }
                final note = noteCtrl.text.trim();
                await DbHelper.instance.insertTransfer(TransferModel(
                  fromAccountId: from,
                  toAccountId: to,
                  amount: amount,
                  date: DateTime.now(),
                  note: note.isEmpty ? null : note,
                ));
                if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                await _load();
                _snack(AppStrings.pick('Transfer dicatat', 'Transfer recorded'));
              },
              child: const Text('Transfer', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteTransfer(TransferModel t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        title: Text(AppStrings.pick('Hapus transfer?', 'Delete transfer?')),
        content: Text(
          AppStrings.pick(
            '${AppFormatters.formatCurrency(t.amount)} dari ${_nameOf(t.fromAccountId)} ke ${_nameOf(t.toAccountId)}. Saldo kedua dompet akan kembali seperti sebelum transfer.',
            '${AppFormatters.formatCurrency(t.amount)} from ${_nameOf(t.fromAccountId)} to ${_nameOf(t.toAccountId)}. Both balances go back to what they were before the transfer.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(AppStrings.pick('Batal', 'Cancel'))),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppStrings.pick('Hapus', 'Delete'), style: TextStyle(color: AppColors.expense)),
          ),
        ],
      ),
    );
    if (ok == true && t.id != null) {
      await DbHelper.instance.deleteTransfer(t.id!);
      await _load();
    }
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return PastelBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          iconTheme: IconThemeData(color: AppColors.onSurface),
          title: Text(
            AppStrings.t('wallets.title'),
            style: TextStyle(
              color: AppColors.onSurface,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        body: _loading
            ? Center(child: CircularProgressIndicator(color: AppColors.accent))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  _buildTotalCard(),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.onSurface,
                            side: BorderSide(color: AppColors.borderStrong),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          onPressed: () => _showAccountDialog(),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(AppStrings.t('wallets.add')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: AppColors.accentText,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          onPressed:
                              _accounts.length < 2 ? null : _showTransferDialog,
                          icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                          label: Text(AppStrings.t('wallets.transfer')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  for (var i = 0; i < _accounts.length; i++)
                    _buildAccountTile(_accounts[i], i),
                  if (_transfers.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      AppStrings.t('wallets.history'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._transfers.take(30).map(_buildTransferTile),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _buildTotalCard() {
    return GlassCard(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(18, 18, 12, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t('wallets.total_n',
                      args: {'n': '${_accounts.length}'}),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    AppFormatters.formatCurrency(_total),
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: _total < 0
                          ? AppColors.expense
                          : AppColors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const ReactiveShiba(pose: ShibaPose.sleepy, size: 86),
        ],
      ),
    );
  }

  static const List<Color> _tileTints = [
    Color(0xFFFFE2C2), // aprikot
    Color(0xFFFFD6DF), // pink
    Color(0xFFFFF0C2), // mentega
    Color(0xFFDDEFD9), // sage
  ];

  Widget _buildAccountTile(AccountModel a, int index) {
    final bal = _balances[a.id] ?? 0;
    final tint = _tileTints[index % _tileTints.length];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        blur: false,
        radius: 22,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: () => _showAccountDialog(existing: a),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppTheme.isDark ? tint.withValues(alpha: 0.22) : tint,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(a.emoji, style: const TextStyle(fontSize: 24)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${AppStrings.t('wallets.opening')} ${AppFormatters.formatCurrency(a.openingBalance)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              AppFormatters.formatCurrency(bal),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: bal < 0 ? AppColors.expense : AppColors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransferTile(TransferModel t) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassCard(
        blur: false,
        radius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Material(
          type: MaterialType.transparency,
          child: ListTile(
            dense: true,
            leading: Icon(Icons.swap_horiz_rounded, color: AppColors.accent),
            title: Text(
              '${_nameOf(t.fromAccountId)} → ${_nameOf(t.toAccountId)}',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            subtitle: Text(
              '${DateFormat('d MMM yyyy, HH:mm').format(t.date)}'
              '${(t.note != null && t.note!.isNotEmpty) ? ' · ${t.note}' : ''}',
              style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppFormatters.formatCurrency(t.amount),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline_rounded,
                      size: 20, color: AppColors.textMuted),
                  onPressed: () => _confirmDeleteTransfer(t),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
