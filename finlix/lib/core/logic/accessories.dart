import '../../models/transaction_model.dart';

/// Aksesori shiba yang terbuka dari streak mencatat terpanjang.
class ShibaAccessory {
  const ShibaAccessory(this.id, this.daysNeeded);

  /// Dipakai juga sebagai kunci teks `accessory.<id>` dan gambar di `ShibaArt`.
  final String id;
  final int daysNeeded;

  static const String none = 'none';

  static const List<ShibaAccessory> all = [
    ShibaAccessory(none, 0),
    ShibaAccessory('bow', 3),
    ShibaAccessory('glasses', 7),
    ShibaAccessory('flower', 14),
    ShibaAccessory('beret', 21),
    ShibaAccessory('party', 30),
    ShibaAccessory('crown', 60),
  ];

  static bool isUnlocked(String id, int bestStreak) =>
      all.any((a) => a.id == id && bestStreak >= a.daysNeeded);

  /// Rangkaian hari mencatat terpanjang yang pernah dicapai.
  static int bestStreak(Iterable<TransactionModel> transactions) {
    final days = transactions
        .map((t) => DateTime.utc(t.date.year, t.date.month, t.date.day))
        .toSet();
    var best = 0;
    for (final d in days) {
      if (days.contains(d.subtract(const Duration(days: 1)))) continue;
      var n = 1;
      while (days.contains(d.add(Duration(days: n)))) {
        n++;
      }
      if (n > best) best = n;
    }
    return best;
  }
}
