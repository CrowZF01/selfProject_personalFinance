import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/l10n/app_strings.dart';
import '../core/services/native_bridge.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/haptics.dart';
import 'glass_card.dart';
import 'sticker_icon.dart';

/// Kartu "Foto struk" di layar Catat: ambil dari kamera atau galeri, lihat besar, hapus.
class ReceiptField extends StatefulWidget {
  const ReceiptField({super.key, required this.image, required this.onChanged});

  final Uint8List? image;
  final ValueChanged<Uint8List?> onChanged;

  /// Batas ukuran satu foto (baris database Android maksimal sekitar 2 MB).
  static const int maxBytes = 1500 * 1024;

  @override
  State<ReceiptField> createState() => _ReceiptFieldState();
}

class _ReceiptFieldState extends State<ReceiptField> {
  bool _busy = false;

  Future<void> _pick(ImageSource source) async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      // Dikecilkan di sini supaya database dan file backup tetap ringan.
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1080,
        maxHeight: 1920,
        imageQuality: 70,
      );
      if (file != null) {
        final bytes = await file.readAsBytes();
        if (bytes.length > ReceiptField.maxBytes) {
          messenger.showSnackBar(SnackBar(content: Text(AppStrings.t('receipt.too_big'))));
        } else {
          Haptics.success();
          widget.onChanged(bytes);
        }
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(AppStrings.t('receipt.failed'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = widget.image;
    return GlassCard(
      blur: false,
      radius: 22,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          if (image != null) ...[
            _Thumbnail(image: image, onRemove: () => widget.onChanged(null)),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t('receipt.title'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppStrings.t(image == null ? 'receipt.hint' : 'receipt.zoom'),
                  style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.textMuted),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (NativeBridge.isAndroid)
                      _source('n_camera', 'receipt.camera', ImageSource.camera),
                    _source('n_photo', 'receipt.gallery', ImageSource.gallery),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _source(String sticker, String key, ImageSource source) => TextButton.icon(
        style: TextButton.styleFrom(
          backgroundColor: AppColors.accentSoft,
          foregroundColor: AppColors.accentOnSoft,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        onPressed: _busy ? null : () => _pick(source),
        icon: StickerIcon(sticker, size: 22, bare: true),
        label: Text(
          AppStrings.t(key),
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
        ),
      );
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.image, required this.onRemove});

  final Uint8List image;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 92,
      height: 118,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 10,
            top: 10,
            bottom: 0,
            child: ReceiptThumbnail(image: image),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: Semantics(
              button: true,
              label: AppStrings.t('receipt.remove'),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  Haptics.light();
                  onRemove();
                },
                child: Padding(
                  padding: const EdgeInsets.only(left: 12, bottom: 12),
                  child: CircleAvatar(
                    radius: 13,
                    backgroundColor: AppColors.onSurface,
                    child: Icon(Icons.close_rounded, size: 16, color: AppColors.background),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Foto kecil; ketuk untuk melihat sepenuh layar.
class ReceiptThumbnail extends StatelessWidget {
  const ReceiptThumbnail({super.key, required this.image});

  final Uint8List image;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppStrings.t('receipt.zoom'),
      child: GestureDetector(
        onTap: () => showReceipt(context, image),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            image,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            cacheWidth: 260,
            errorBuilder: (_, _, _) => ColoredBox(
              color: AppColors.trackSurface,
              child: Icon(Icons.broken_image_outlined, color: AppColors.textMuted),
            ),
          ),
        ),
      ),
    );
  }
}

/// Foto struk sepenuh layar; bisa dicubit untuk memperbesar.
Future<void> showReceipt(BuildContext context, Uint8List image) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            maxScale: 5,
            child: Center(child: Image.memory(image, fit: BoxFit.contain)),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: IconButton(
                tooltip: AppStrings.t('receipt.close'),
                color: Colors.white,
                iconSize: 28,
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
