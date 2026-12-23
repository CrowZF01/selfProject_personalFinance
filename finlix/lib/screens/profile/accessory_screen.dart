import 'package:flutter/material.dart';
import '../../core/art/shiba_art.dart';
import '../../core/database/db_helper.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/logic/accessories.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/haptics.dart';
import '../../widgets/confetti_burst.dart';
import '../../widgets/reactive_shiba.dart';
import '../../widgets/shiba_mascot.dart' show AccessoryPreview;
import '../../widgets/sub_page.dart';

/// Memilih aksesori shiba. Terbuka satu per satu dari streak mencatat terpanjang.
class AccessoryScreen extends StatefulWidget {
  const AccessoryScreen({super.key});

  @override
  State<AccessoryScreen> createState() => _AccessoryScreenState();
}

class _AccessoryScreenState extends State<AccessoryScreen> {
  int? _best;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await DbHelper.instance.getAllTransactions();
    if (mounted) setState(() => _best = ShibaAccessory.bestStreak(all));
  }

  Future<void> _pick(ShibaAccessory item, bool unlocked) async {
    if (!unlocked) {
      Haptics.light();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(AppStrings.t('acc.locked', args: {'n': '${item.daysNeeded}'})),
          ),
        );
      return;
    }
    Haptics.success();
    setState(() => ShibaArt.accessory.value = item.id);
    if (item.id != ShibaAccessory.none) ConfettiBurst.show(context);
    await DbHelper.instance.setSetting('shiba_accessory', item.id);
  }

  @override
  Widget build(BuildContext context) {
    final best = _best ?? 0;
    return SubPage(
      title: AppStrings.t('acc.title'),
      loading: _best == null,
      children: [
        const Center(child: ReactiveShiba(pose: ShibaPose.sit, size: 170)),
        const SizedBox(height: 10),
        Text(
          AppStrings.t('acc.intro', args: {'n': '$best'}),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, height: 1.45, color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final item in ShibaAccessory.all) _tile(item, best >= item.daysNeeded),
          ],
        ),
      ],
    );
  }

  Widget _tile(ShibaAccessory item, bool unlocked) {
    final selected = ShibaArt.accessory.value == item.id;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: () => _pick(item, unlocked),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 104,
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.accentSoft : AppColors.cardSurface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.borderSubtle,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Opacity(
                opacity: unlocked ? 1 : 0.35,
                child: AccessoryPreview(id: item.id),
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.t('acc.${item.id}'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              Text(
                unlocked
                    ? AppStrings.t(selected ? 'acc.worn' : 'acc.unlocked')
                    : AppStrings.t('acc.need', args: {'n': '${item.daysNeeded}'}),
                style: TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
