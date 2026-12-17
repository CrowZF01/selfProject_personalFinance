import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../core/database/db_helper.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/account_model.dart';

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
    return 'Dompet #$id';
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
            existing == null ? 'Tambah Dompet' : 'Ubah Dompet',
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
                  decoration: _fieldDecoration('Nama dompet', hint: 'mis. Tunai, BCA, GoPay'),
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: balCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: _amountFormatters,
                  decoration: _fieldDecoration(
                    'Saldo awal',
                    hint: 'Saldo dompet sebelum dicatat di aplikasi',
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
                    _snack('Dompet dihapus');
                  } on StateError catch (e) {
                    setLocal(() => error = e.message);
                  }
                },
                child: Text('Hapus', style: TextStyle(color: AppColors.expense)),
              ),
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text('Batal', style: TextStyle(color: AppColors.textMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00583A),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                final name = nameCtrl.text.trim();
                final opening = balCtrl.text.trim().isEmpty ? 0.0 : _parseAmount(balCtrl.text);
                if (name.isEmpty) {
                  setLocal(() => error = 'Nama dompet wajib diisi.');
                  return;
                }
                if (opening == null) {
                  setLocal(() => error = 'Saldo awal tidak valid.');
                  return;
                }
                final dup = _accounts.any(
                  (a) => a.id != existing?.id && a.name.toLowerCase() == name.toLowerCase(),
                );
                if (dup) {
                  setLocal(() => error = 'Nama dompet sudah dipakai.');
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
              child: const Text('Simpan', style: TextStyle(color: Colors.white)),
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
          title: const Text(
            'Transfer Antar Dompet',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                picker('Dari', from, (v) => setLocal(() => from = v)),
                picker('Ke', to, (v) => setLocal(() => to = v)),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: _amountFormatters,
                  decoration: _fieldDecoration('Nominal'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: _fieldDecoration('Catatan (opsional)'),
                ),
                const SizedBox(height: 8),
                Text(
                  'Transfer tidak dihitung sebagai pemasukan atau pengeluaran.',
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
              child: Text('Batal', style: TextStyle(color: AppColors.textMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00583A),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                final amount = _parseAmount(amountCtrl.text);
                if (from == to) {
                  setLocal(() => error = 'Dompet asal dan tujuan harus berbeda.');
                  return;
                }
                if (amount == null || amount <= 0) {
                  setLocal(() => error = 'Masukkan nominal yang valid.');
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
                _snack('Transfer dicatat');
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
        title: const Text('Hapus transfer?'),
        content: Text(
          '${AppFormatters.formatCurrency(t.amount)} dari ${_nameOf(t.fromAccountId)} '
          'ke ${_nameOf(t.toAccountId)}. Saldo kedua dompet akan kembali seperti sebelum transfer.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Hapus', style: TextStyle(color: AppColors.expense)),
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: AppColors.onSurface),
        title: Text(
          'Dompet',
          style: TextStyle(
            color: AppColors.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                _buildTotalCard(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showAccountDialog(),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Tambah Dompet'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00583A),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _accounts.length < 2 ? null : _showTransferDialog,
                        icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                        label: const Text('Transfer'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ..._accounts.map(_buildAccountTile),
                if (_transfers.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Riwayat Transfer',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._transfers.take(30).map(_buildTransferTile),
                ],
              ],
            ),
    );
  }

  Widget _buildTotalCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.mintSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.mintSoftBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total Saldo (${_accounts.length} dompet)',
            style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
          ),
          const SizedBox(height: 4),
          Text(
            AppFormatters.formatCurrency(_total),
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: _total < 0 ? AppColors.expense : AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountTile(AccountModel a) {
    final bal = _balances[a.id] ?? 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          onTap: () => _showAccountDialog(existing: a),
          leading: Text(a.emoji, style: const TextStyle(fontSize: 26)),
          title: Text(
            a.name,
            style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.onSurface),
          ),
          subtitle: Text(
            'Saldo awal ${AppFormatters.formatCurrency(a.openingBalance)}',
            style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
          ),
          trailing: Text(
            AppFormatters.formatCurrency(bal),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: bal < 0 ? AppColors.expense : AppColors.onSurface,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTransferTile(TransferModel t) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.cardSurfaceAlt,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          dense: true,
          leading: Icon(Icons.swap_horiz_rounded, color: AppColors.primary),
          title: Text(
            '${_nameOf(t.fromAccountId)} → ${_nameOf(t.toAccountId)}',
            style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.onSurface),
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
                style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.onSurface),
              ),
              IconButton(
                icon: Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.textMuted),
                onPressed: () => _confirmDeleteTransfer(t),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
