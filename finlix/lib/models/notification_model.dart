import 'package:flutter/material.dart';
import '../core/l10n/app_strings.dart';

enum NotificationType {
  budgetAlert,
  potMilestone,
  paydayReminder,
  dailyReminder,
  smartInsight,
}

/// Nama kategori notifikasi sesuai bahasa aktif. Nilai aslinya (Indonesia) tetap dipakai sebagai kunci.
String notificationTagLabel(String tag) => switch (tag) {
      'Semua' => AppStrings.t('common.all'),
      'Anggaran' => 'Budget',
      'Tabungan' => 'Pot',
      'Pengingat' => AppStrings.pick('Pengingat', 'Reminders'),
      'Wawasan' => AppStrings.pick('Wawasan', 'Insights'),
      _ => tag,
    };

class NotificationItem {
  final String id;
  final String title;
  final String message;
  final NotificationType type;
  final DateTime timestamp;
  final bool isRead;
  final int? actionTab; // 0: Home, 1: Analytics, 2: Pots, 3: Profile
  final String? actionLabel;
  /// Kunci ikon di `StickerArt`.
  final String sticker;
  final Color iconColor;
  final String categoryTag; // 'Anggaran', 'Tabungan', 'Pengingat', 'Wawasan'

  const NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.timestamp,
    this.isRead = false,
    this.actionTab,
    this.actionLabel,
    required this.sticker,
    required this.iconColor,
    required this.categoryTag,
  });

  NotificationItem copyWith({
    String? id,
    String? title,
    String? message,
    NotificationType? type,
    DateTime? timestamp,
    bool? isRead,
    int? actionTab,
    String? actionLabel,
    String? sticker,
    Color? iconColor,
    String? categoryTag,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      actionTab: actionTab ?? this.actionTab,
      actionLabel: actionLabel ?? this.actionLabel,
      sticker: sticker ?? this.sticker,
      iconColor: iconColor ?? this.iconColor,
      categoryTag: categoryTag ?? this.categoryTag,
    );
  }
}
