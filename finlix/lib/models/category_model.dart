import 'package:flutter/material.dart';

class CategoryModel {
  final String id;
  final String name;
  final IconData icon;
  final Color color;

  /// Kunci gambar di `StickerArt.all`; null untuk kategori bawaan (dipetakan lewat id).
  final String? stickerKey;

  /// Kategori pengeluaran (true) atau pemasukan (false). Hanya bermakna untuk kategori buatan.
  final bool isExpense;

  /// Kategori buatan yang sudah dihapus pengguna: tidak bisa dipilih lagi, tetapi nama dan ikonnya
  /// tetap dipakai oleh transaksi lama.
  final bool archived;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    this.stickerKey,
    this.isExpense = true,
    this.archived = false,
  });

  bool get isCustom => stickerKey != null;

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'type': isExpense ? 'expense' : 'income',
        'icon_key': stickerKey ?? 'shopping',
        'color': color.toARGB32(),
        'archived': archived ? 1 : 0,
      };

  factory CategoryModel.fromMap(Map<String, Object?> map) => CategoryModel(
        id: map['id'] as String,
        name: map['name'] as String,
        icon: Icons.label_rounded,
        color: Color((map['color'] as num).toInt()),
        stickerKey: map['icon_key'] as String,
        isExpense: map['type'] != 'income',
        archived: map['archived'] == 1,
      );
}
