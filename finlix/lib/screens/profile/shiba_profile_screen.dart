import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/art/shiba_art.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/logic/shiba_day.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/shiba_prefs.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/haptics.dart';
import '../../widgets/confetti_burst.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/meadow_backdrop.dart';
import '../../widgets/pastel_background.dart';
import '../../widgets/reactive_shiba.dart';
import '../../widgets/shiba_mascot.dart' show ShibaCloseUp;
import '../../widgets/sticker_icon.dart';
import '../../widgets/sub_page.dart';

/// Halaman shiba: mendandaninya dari kepala sampai kaki. Ketukan hanya mencoba di panggung;
/// tombol Pakai menyimpannya untuk semua layar. Nama dan ulang tahun lewat tombol pensil.
class ShibaProfileScreen extends StatefulWidget {
  const ShibaProfileScreen({super.key});

  @override
  State<ShibaProfileScreen> createState() => _ShibaProfileScreenState();
}

class _ShibaProfileScreenState extends State<ShibaProfileScreen> {
  static const int _columns = 4;

  final math.Random _random = math.Random();
  ShibaOutfit _draft = ShibaArt.outfit.value;
  WearSlot _slot = WearSlot.head;
  bool _saving = false;

  void _pick(String id) {
    Haptics.light();
    setState(() => _draft = _draft.wear(_slot, id));
  }

  void _shuffle() {
    Haptics.light();
    setState(() => _draft = ShibaOutfit.random(_random));
  }

  Future<void> _wear() async {
    if (_saving || _draft == ShibaArt.outfit.value) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ShibaPrefs.saveOutfit(_draft);
      Haptics.success();
      if (mounted) ConfettiBurst.show(context);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(AppStrings.t('wear.failed'))));
    }
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _editProfile() => showPastelSheet<void>(
        context,
        title: AppStrings.t('shiba.edit'),
        builder: (_, _) => const _ShibaNameForm(),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AppTheme.themeNotifier, AppStrings.shibaName]),
      builder: (context, _) => _page(),
    );
  }

  Widget _page() {
    final worn = _draft == ShibaArt.outfit.value;
    return PastelBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          foregroundColor: AppColors.onSurface,
          titleSpacing: 0,
          title: Row(
            children: [
              Flexible(
                child: Text(
                  AppStrings.shibaLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              IconButton(
                tooltip: AppStrings.t('shiba.edit'),
                onPressed: _editProfile,
                icon: Icon(Icons.edit_outlined, size: 20, color: AppColors.accentOnSoft),
              ),
            ],
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  children: [
                    _stage(),
                    const SizedBox(height: 14),
                    _wardrobe(),
                    const SizedBox(height: 12),
                    Text(
                      AppStrings.t(
                        worn && _draft != const ShibaOutfit() ? 'wear.worn_hint' : 'wear.hint',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: PrimaryButton(
                  label: AppStrings.t(worn ? 'wear.worn' : 'wear.wear'),
                  onPressed: _wear,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stage() => ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: SizedBox(
          height: 296,
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: MeadowPainter(
                      part: DayPart.at(DateTime.now()),
                      dark: AppTheme.isDark,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 14,
                child: Center(
                  child: ReactiveShiba(pose: ShibaPose.happy, size: 226, outfit: _draft),
                ),
              ),
              Positioned(
                right: 10,
                top: 10,
                child: TextButton.icon(
                  onPressed: _shuffle,
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.accentOnSoft,
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.shuffle_rounded, size: 18),
                  label: Text(
                    AppStrings.t('wear.shuffle'),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _wardrobe() {
    final ids = ShibaOutfit.choices[_slot]!;
    return GlassCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Row(
            children: [for (final slot in WearSlot.values) Expanded(child: _tab(slot))],
          ),
          const SizedBox(height: 10),
          for (var row = 0; row < 2; row++)
            Padding(
              padding: EdgeInsets.only(top: row == 0 ? 0 : 7),
              child: Row(
                children: [
                  for (var i = row * _columns; i < (row + 1) * _columns; i++) ...[
                    if (i % _columns != 0) const SizedBox(width: 7),
                    Expanded(
                      // Tempat kosong tetap setinggi ubin supaya kartunya tidak naik-turun.
                      child: i < ids.length
                          ? _tile(ids[i])
                          : const ExcludeSemantics(child: SizedBox(height: _tileHeight)),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  static const double _tileHeight = 88;

  Widget _tab(WearSlot slot) {
    final active = slot == _slot;
    return Semantics(
      selected: active,
      button: true,
      child: Material(
        color: active ? AppColors.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => setState(() => _slot = slot),
          child: SizedBox(
            height: 44,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  AppStrings.t('wear.${slot.name}'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: active ? AppColors.accentText : AppColors.textMuted,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tile(String id) {
    final selected = _draft[_slot] == id;
    // Ubin memakai warna bulu yang sedang dicoba, tanpa barang lain yang menutupi.
    final sample = ShibaOutfit(coat: _draft.coat).wear(_slot, id);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.accentSoft : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected ? AppColors.accent : AppColors.borderSubtle,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _pick(id),
          child: SizedBox(
            height: _tileHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ShibaCloseUp(slot: _slot, outfit: sample),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        AppStrings.t('wear.${_slot.name}.$id'),
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Isi lembar bawah: nama shiba dan tanggal ulang tahun pemilik (dirayakan shiba di Home).
class _ShibaNameForm extends StatefulWidget {
  const _ShibaNameForm();

  @override
  State<_ShibaNameForm> createState() => _ShibaNameFormState();
}

class _ShibaNameFormState extends State<_ShibaNameForm> {
  static const List<String> _ideas = ['Mochi', 'Boba', 'Kopi', 'Onigiri'];

  late final TextEditingController _name =
      TextEditingController(text: AppStrings.shibaName.value);
  late String? _birthday = ShibaPrefs.birthday;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// 'MM-dd' menjadi tanggal; memakai tahun kabisat supaya 29 Februari sah.
  static DateTime? _parse(String? value) =>
      value == null ? null : DateTime.tryParse('2024-$value');

  Future<void> _pickBirthday() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _parse(_birthday) ?? DateTime(2024, 1, 1),
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(2024, 12, 31),
      helpText: AppStrings.t('shiba.birthday_help'),
    );
    if (picked != null && mounted) {
      setState(() => _birthday = DateFormat('MM-dd', 'en_US').format(picked));
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ShibaPrefs.save(name: _name.text, birthday: _birthday);
      // Notifikasi yang sudah terjadwal ikut memakai nama baru.
      NotificationService.instance.refreshUnreadCount();
      Haptics.success();
      messenger.showSnackBar(SnackBar(content: Text(AppStrings.t('shiba.saved'))));
      if (mounted) Navigator.pop(context);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(AppStrings.t('onb.save_failed'))));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final date = _parse(_birthday);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _name,
          maxLength: ShibaPrefs.maxNameLength,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: AppStrings.t('shiba.name'),
            counterText: '',
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final idea in _ideas)
              PillChoice(
                label: idea,
                selected: _name.text.trim() == idea,
                onTap: () => setState(() => _name.text = idea),
              ),
          ],
        ),
        const SizedBox(height: 16),
        GlassCard(
          blur: false,
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          onTap: _pickBirthday,
          child: Row(
            children: [
              const StickerIcon('n_cake', size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t('shiba.birthday'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      date == null
                          ? AppStrings.t('shiba.birthday_none')
                          : DateFormat('d MMMM').format(date),
                      style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              if (date != null)
                IconButton(
                  tooltip: AppStrings.t('common.delete'),
                  onPressed: () => setState(() => _birthday = null),
                  icon: Icon(Icons.close_rounded, color: AppColors.textMuted),
                )
              else
                const SizedBox(width: 48, height: 48),
            ],
          ),
        ),
        const SizedBox(height: 18),
        PrimaryButton(label: AppStrings.t('common.save'), onPressed: _saving ? null : _save),
      ],
    );
  }
}
