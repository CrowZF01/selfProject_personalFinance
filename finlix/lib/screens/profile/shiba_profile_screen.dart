import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/shiba_prefs.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/haptics.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/reactive_shiba.dart';
import '../../widgets/shiba_mascot.dart';
import '../../widgets/sub_page.dart';

/// Memberi nama shiba dan mengisi tanggal ulang tahun pemilik (dirayakan shiba di Home).
class ShibaProfileScreen extends StatefulWidget {
  const ShibaProfileScreen({super.key});

  @override
  State<ShibaProfileScreen> createState() => _ShibaProfileScreenState();
}

class _ShibaProfileScreenState extends State<ShibaProfileScreen> {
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

  String get _shownName {
    final name = _name.text.trim();
    return name.isEmpty ? AppStrings.defaultShibaName : name;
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
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(AppStrings.t('onb.save_failed'))));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final date = _parse(_birthday);
    return SubPage(
      title: AppStrings.t('shiba.title'),
      children: [
        const Center(child: ReactiveShiba(pose: ShibaPose.happy, size: 150)),
        const SizedBox(height: 8),
        Text(
          _shownName,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 14),
        GlassCard(
          child: Column(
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
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassCard(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          onTap: _pickBirthday,
          child: Row(
            children: [
              Icon(Icons.cake_outlined, color: AppColors.accentOnSoft),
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
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            AppStrings.t('shiba.preview'),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
            ),
          ),
        ),
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const ShibaMascot(pose: ShibaPose.avatar, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t('push.evening_title', args: {'shiba': _shownName}),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      AppStrings.t('push.evening_1'),
                      style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        PrimaryButton(label: AppStrings.t('common.save'), onPressed: _saving ? null : _save),
      ],
    );
  }
}
