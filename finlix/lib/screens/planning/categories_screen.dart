import 'package:flutter/material.dart';
import '../../core/art/sticker_art.dart';
import '../../core/data/default_categories.dart';
import '../../core/database/db_helper.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/haptics.dart';
import '../../models/category_model.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/reactive_shiba.dart';
import '../../widgets/sticker_icon.dart';
import '../../widgets/sub_page.dart';

/// Warna yang ditawarkan untuk kategori buatan (dipakai di grafik Analitik).
const List<Color> _palette = [
  Color(0xFFE8935A),
  Color(0xFFE88AA5),
  Color(0xFFA58BD6),
  Color(0xFF6FA8C9),
  Color(0xFF62B5B0),
  Color(0xFF8DB27A),
  Color(0xFFE3B94F),
  Color(0xFFB07A4F),
];

/// Muat ulang kategori buatan dari database ke memori.
Future<void> reloadCustomCategories() async {
  DefaultCategories.setCustom(await DbHelper.instance.getCustomCategories());
}

/// Lembar tambah/ubah kategori. Mengembalikan kategori yang tersimpan, atau null bila dibatalkan.
Future<CategoryModel?> showCategoryEditor(
  BuildContext context, {
  CategoryModel? existing,
  bool isExpense = true,
}) {
  final name = TextEditingController(text: existing?.name ?? '');
  var icon = existing?.stickerKey ?? StickerArt.pickable.first;
  var color = existing?.color ??
      _palette[DefaultCategories.custom.length % _palette.length];
  var expense = existing?.isExpense ?? isExpense;
  String? error;
  var saving = false;

  return showPastelSheet<CategoryModel>(
    context,
    title: AppStrings.t(existing == null ? 'cats.add' : 'cats.edit'),
    builder: (ctx, setState) {
      Future<void> save() async {
        final text = name.text.trim();
        final duplicate = DefaultCategories.forType(expense: expense).any((c) =>
            c.id != existing?.id &&
            AppStrings.category(c.id, fallback: c.name).toLowerCase() == text.toLowerCase());
        if (text.isEmpty || duplicate) {
          setState(() => error = AppStrings.t(duplicate ? 'cats.duplicate' : 'cats.need_name'));
          return;
        }
        if (saving) return;
        saving = true;
        final item = CategoryModel(
          id: existing?.id ?? 'cus_${DateTime.now().millisecondsSinceEpoch}',
          name: text,
          icon: Icons.label_rounded,
          color: color,
          stickerKey: icon,
          isExpense: expense,
        );
        try {
          await DbHelper.instance.saveCustomCategory(item);
          await reloadCustomCategories();
          Haptics.success();
          if (ctx.mounted) Navigator.pop(ctx, item);
        } catch (_) {
          saving = false;
          setState(() => error = AppStrings.t('onb.save_failed'));
        }
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: name,
            maxLength: 20,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: AppStrings.t('cats.name'),
              errorText: error,
              counterText: '',
            ),
          ),
          const SizedBox(height: 14),
          // Jenis tidak bisa diubah setelah dibuat: transaksi lama sudah tercatat dengan jenis itu.
          if (existing == null) ...[
            Wrap(
              spacing: 8,
              children: [
                PillChoice(
                  label: AppStrings.t('common.expense'),
                  selected: expense,
                  onTap: () => setState(() => expense = true),
                ),
                PillChoice(
                  label: AppStrings.t('common.income'),
                  selected: !expense,
                  onTap: () => setState(() => expense = false),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          _label('cats.icon'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final key in StickerArt.pickable)
                GestureDetector(
                  onTap: () {
                    Haptics.tap();
                    setState(() => icon = key);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: key == icon ? AppColors.accent : Colors.transparent,
                        width: 2.4,
                      ),
                    ),
                    child: StickerIcon(key, size: 44),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          _label('cats.color'),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              for (final c in _palette)
                GestureDetector(
                  onTap: () {
                    Haptics.tap();
                    setState(() => color = c);
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: c == color ? AppColors.onSurface : Colors.transparent,
                        width: 2.6,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 22),
          PrimaryButton(label: AppStrings.t('common.save'), onPressed: save),
        ],
      );
    },
  );
}

Widget _label(String key) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        AppStrings.t(key),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.textMuted,
        ),
      ),
    );

/// Kelola kategori buatan sendiri.
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  List<CategoryModel> get _items =>
      DefaultCategories.custom.where((c) => !c.archived).toList();

  Future<void> _edit([CategoryModel? item]) async {
    await showCategoryEditor(context, existing: item);
    if (mounted) setState(() {});
  }

  Future<void> _delete(CategoryModel item) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await confirmAction(
      context,
      title: AppStrings.t('cats.delete_title', args: {'name': item.name}),
      body: AppStrings.t('cats.delete_body'),
      ok: AppStrings.t('common.delete'),
      cancel: AppStrings.t('common.cancel'),
    );
    if (!ok) return;
    final removed = await DbHelper.instance.removeCustomCategory(item.id);
    await reloadCustomCategories();
    if (!mounted) return;
    setState(() {});
    messenger.showSnackBar(
      SnackBar(content: Text(AppStrings.t(removed ? 'cats.deleted' : 'cats.archived'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return SubPage(
      title: AppStrings.t('cats.title'),
      onAdd: _edit,
      addLabel: AppStrings.t('cats.add'),
      children: [
        Text(
          AppStrings.t('cats.intro'),
          style: TextStyle(fontSize: 13.5, height: 1.45, color: AppColors.textMuted),
        ),
        const SizedBox(height: 14),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 30),
            child: Column(
              children: [
                const ReactiveShiba(pose: ShibaPose.sit, size: 130),
                const SizedBox(height: 12),
                Text(
                  AppStrings.t('cats.empty'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.onSurface),
                ),
              ],
            ),
          ),
        for (final c in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              blur: false,
              radius: 22,
              padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
              onTap: () => _edit(c),
              child: Row(
                children: [
                  StickerIcon(c.stickerKey!, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.name,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        Text(
                          AppStrings.t(c.isExpense ? 'common.expense' : 'common.income'),
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(color: c.color, shape: BoxShape.circle),
                  ),
                  IconButton(
                    tooltip: AppStrings.t('common.delete'),
                    onPressed: () => _delete(c),
                    icon: Icon(Icons.delete_outline_rounded, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
