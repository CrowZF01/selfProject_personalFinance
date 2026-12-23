import 'dart:math' as math;

/// Bagian tubuh shiba yang bisa didandani, urut seperti tab di halaman shiba.
enum WearSlot { head, eye, neck, top, feet, coat }

/// Satu setelan shiba: id pilihan untuk tiap [WearSlot]. Semua pilihan bebas dipakai sejak awal.
class ShibaOutfit {
  const ShibaOutfit({
    this.head = none,
    this.eye = none,
    this.neck = none,
    this.top = none,
    this.feet = none,
    this.coat = autoCoat,
  });

  /// Tanpa hiasan (di leher: kalung koin bawaan).
  static const String none = 'none';

  /// Warna bulu mengikuti tema: oranye di mode terang, hitam di mode gelap.
  static const String autoCoat = 'auto';

  /// Id pilihan per bagian. Nama yang tampil: teks `wear.<bagian>.<id>`.
  static const Map<WearSlot, List<String>> choices = {
    WearSlot.head: [none, 'bow', 'flower', 'beanie', 'beret', 'straw', 'crown', 'party'],
    WearSlot.eye: [none, 'round', 'sun', 'heart'],
    WearSlot.neck: [none, 'scarf', 'bowtie', 'bandana'],
    WearSlot.top: [none, 'sweater', 'hoodie', 'raincoat', 'batik'],
    WearSlot.feet: [none, 'socks', 'shoes', 'boots'],
    WearSlot.coat: [autoCoat, 'orange', 'black', 'cream', 'red'],
  };

  final String head;
  final String eye;
  final String neck;
  final String top;
  final String feet;
  final String coat;

  String operator [](WearSlot slot) => switch (slot) {
        WearSlot.head => head,
        WearSlot.eye => eye,
        WearSlot.neck => neck,
        WearSlot.top => top,
        WearSlot.feet => feet,
        WearSlot.coat => coat,
      };

  /// Salinan dengan pilihan [id] di bagian [slot].
  ShibaOutfit wear(WearSlot slot, String id) {
    String pick(WearSlot s) => s == slot ? id : this[s];
    return ShibaOutfit(
      head: pick(WearSlot.head),
      eye: pick(WearSlot.eye),
      neck: pick(WearSlot.neck),
      top: pick(WearSlot.top),
      feet: pick(WearSlot.feet),
      coat: pick(WearSlot.coat),
    );
  }

  static ShibaOutfit random(math.Random random) {
    var outfit = const ShibaOutfit();
    choices.forEach((slot, ids) {
      outfit = outfit.wear(slot, ids[random.nextInt(ids.length)]);
    });
    return outfit;
  }

  /// Bentuk yang disimpan di pengaturan, mis. `beanie,none,scarf,sweater,socks,auto`.
  String encode() => [for (final slot in WearSlot.values) this[slot]].join(',');

  /// Kebalikan [encode]; id yang tidak dikenal diabaikan.
  static ShibaOutfit decode(String value) {
    var outfit = const ShibaOutfit();
    final ids = value.split(',');
    for (final slot in WearSlot.values) {
      if (slot.index < ids.length && choices[slot]!.contains(ids[slot.index])) {
        outfit = outfit.wear(slot, ids[slot.index]);
      }
    }
    return outfit;
  }

  /// Aksesori tunggal dari versi 1.1.0 (`shiba_accessory`).
  static ShibaOutfit fromOldAccessory(String id) {
    if (id == 'glasses') return const ShibaOutfit(eye: 'round');
    return choices[WearSlot.head]!.contains(id) ? ShibaOutfit(head: id) : const ShibaOutfit();
  }

  @override
  bool operator ==(Object other) => other is ShibaOutfit && other.encode() == encode();

  @override
  int get hashCode => encode().hashCode;
}
