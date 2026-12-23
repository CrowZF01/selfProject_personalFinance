import '../../models/transaction_model.dart';

/// Bagian hari menurut jam di HP.
enum DayPart {
  morning, // 05.00 - 10.00
  day, // 10.00 - 18.00
  evening, // 18.00 - 21.00
  night; // 21.00 - 05.00

  static DayPart at(DateTime now) => switch (now.hour) {
        >= 5 && < 10 => morning,
        >= 10 && < 18 => day,
        >= 18 && < 21 => evening,
        _ => night,
      };
}

/// Hari yang dirayakan shiba.
enum Holiday {
  independence,
  eid,
  birthday,
  newYear;

  /// Aksesori yang dipakai hari itu (id di `ShibaArt.accessorySvg`); null = aksesori biasa.
  String? get accessory => switch (this) {
        independence => 'band',
        birthday => 'party',
        _ => null,
      };

  /// Perayaan pada tanggal [now], atau null. [birthday] berbentuk 'MM-dd'.
  /// Ulang tahun didahulukan bila bertepatan dengan hari lain.
  static Holiday? forDate(DateTime now, {String? birthday}) {
    if (_isBirthday(now, birthday)) return Holiday.birthday;
    if (now.month == 8 && now.day == 17) return independence;
    if ((now.month == 12 && now.day == 31) || (now.month == 1 && now.day == 1)) return newYear;
    if (_isEid(now)) return eid;
    return null;
  }

  static bool _isBirthday(DateTime now, String? birthday) {
    final parts = (birthday ?? '').split('-');
    if (parts.length != 2) return false;
    final month = int.tryParse(parts[0]), day = int.tryParse(parts[1]);
    if (month == null || day == null) return false;
    // Lahir 29 Februari: dirayakan 28 Februari di tahun biasa.
    final last = DateTime(now.year, month + 1, 0).day;
    return now.month == month && now.day == (day > last ? last : day);
  }

  /// Idul Fitri dirayakan tiga hari. Tanggalnya dihitung dari kalender Hijriah aritmetik, yang bisa
  /// berbeda satu hari dari ketetapan pemerintah; rentang tiga hari menutup selisih itu.
  static bool _isEid(DateTime now) {
    final today = DateTime.utc(now.year, now.month, now.day);
    final guess = ((now.year - 622) * 33 / 32).floor();
    for (var year = guess - 1; year <= guess + 2; year++) {
      final diff = today.difference(eidDate(year)).inDays;
      if (diff >= 0 && diff < 3) return true;
    }
    return false;
  }

  /// 1 Syawal tahun Hijriah [year] (UTC, tanpa jam).
  static DateTime eidDate(int year) {
    // Sembilan bulan pertama selalu 266 hari; 11 tahun kabisat tiap 30 tahun.
    final days = 266 + (year - 1) * 354 + (3 + 11 * year) ~/ 30;
    return DateTime.utc(622, 7, 19).add(Duration(days: days));
  }
}

/// Isi mangkuk makan shiba, diisi oleh kebiasaan mencatat.
class BowlState {
  const BowlState({required this.todayCount, required this.fill, required this.week});

  /// Banyaknya transaksi bertanggal hari ini.
  final int todayCount;

  /// 0 kosong, 1 sedikit, 2 setengah, 3 penuh. Berkurang seiring sore dan malam.
  final int fill;

  /// Tujuh hari terakhir (terlama dulu, terakhir = hari ini): true bila mencatat.
  final List<bool> week;

  bool get fed => todayCount > 0;

  static BowlState compute(Iterable<TransactionModel> transactions, DateTime now) {
    final counts = <DateTime, int>{};
    for (final t in transactions) {
      counts.update(DateTime(t.date.year, t.date.month, t.date.day), (n) => n + 1,
          ifAbsent: () => 1);
    }
    final today = counts[DateTime(now.year, now.month, now.day)] ?? 0;
    return BowlState(
      todayCount: today,
      fill: today == 0
          ? 0
          : now.hour < 15
              ? 3
              : now.hour < 21
                  ? 2
                  : 1,
      week: [
        for (var i = 6; i >= 0; i--)
          (counts[DateTime(now.year, now.month, now.day - i)] ?? 0) > 0,
      ],
    );
  }
}

/// Apa yang sedang dilakukan shiba di kartunya.
enum ShibaActivity { eating, celebrating, waiting, yawning, playing, resting, sleeping }

ShibaActivity shibaActivity({
  required DayPart part,
  required bool fed,
  required bool eating,
  required bool awake,
  Holiday? holiday,
}) {
  if (eating) return ShibaActivity.eating;
  if (holiday != null) return ShibaActivity.celebrating;
  if (part == DayPart.night && !awake) return ShibaActivity.sleeping;
  if (!fed) return ShibaActivity.waiting;
  return switch (part) {
    DayPart.morning => ShibaActivity.yawning,
    DayPart.day => ShibaActivity.playing,
    _ => ShibaActivity.resting,
  };
}
