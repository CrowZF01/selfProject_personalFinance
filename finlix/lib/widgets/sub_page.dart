import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import 'fade_in_slide.dart';
import 'pastel_background.dart';
import 'sticker_icon.dart';

/// Kerangka halaman turunan (dibuka dari Profil, Home, atau Analitik): latar pastel, judul, dan
/// isi yang bisa digulir dengan kartu yang muncul bertahap.
class SubPage extends StatelessWidget {
  const SubPage({
    super.key,
    required this.title,
    required this.children,
    this.loading = false,
    this.onAdd,
    this.addLabel,
  });

  final String title;
  final List<Widget> children;
  final bool loading;
  final VoidCallback? onAdd;
  final String? addLabel;

  @override
  Widget build(BuildContext context) {
    return PastelBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          foregroundColor: AppColors.onSurface,
          title: Text(
            title,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
          ),
        ),
        floatingActionButton: onAdd == null || loading
            ? null
            : FloatingActionButton.extended(
                onPressed: onAdd,
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.accentText,
                icon: const Icon(Icons.add_rounded),
                label: Text(
                  addLabel ?? '',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
        body: loading
            ? Center(child: CircularProgressIndicator(color: AppColors.primary))
            : ListView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16, 4, 16, onAdd == null ? 28 : 96),
                children: [
                  for (var i = 0; i < children.length; i++)
                    FadeInSlide(index: i, child: children[i]),
                ],
              ),
      ),
    );
  }
}

/// Lembar bawah standar: sudut membulat, naik mengikuti keyboard, isi bisa digulir.
Future<T?> showPastelSheet<T>(
  BuildContext context, {
  required String title,
  required Widget Function(BuildContext context, StateSetter setState) builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => SafeArea(
        child: Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.88),
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderStrong,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 14),
                builder(ctx, setState),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Tombol utama selebar lembar/halaman.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.accentText,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        ),
        onPressed: onPressed,
        child: Text(
          label,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

/// Pilihan berbentuk pil; dipakai untuk jenis, frekuensi, dan dompet.
class PillChoice extends StatelessWidget {
  const PillChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.sticker,
  });

  final String label;

  /// Kunci ikon di depan teks (`StickerArt`).
  final String? sticker;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.accentSoft : AppColors.cardSurface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? AppColors.accent : AppColors.borderSubtle,
            width: selected ? 1.8 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (sticker != null) ...[
                  StickerIcon(sticker!, size: 20, bare: true),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: selected ? AppColors.accentOnSoft : AppColors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dialog ya/tidak. True bila disetujui.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String body,
  required String ok,
  required String cancel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(cancel)),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(ok, style: TextStyle(color: AppColors.expense)),
        ),
      ],
    ),
  );
  return result ?? false;
}
