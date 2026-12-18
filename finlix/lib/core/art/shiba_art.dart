/// Gambar maskot shiba inu FinLix sebagai string SVG (digambar sendiri, bukan tiruan karakter mana pun).
///
/// Satu desain dipakai di semua layar, hanya pose dan ekspresinya yang berbeda:
/// - [ShibaPose.peek]/[ShibaPose.peekHappy]: kepala + dua cakar, untuk mengintip di atas kartu.
/// - [ShibaPose.avatar]: kepala saja (tanpa cakar), untuk lingkaran avatar.
/// - [ShibaPose.sit]/[ShibaPose.sleepy]/[ShibaPose.celebrate]: badan penuh duduk.
///
/// Mode gelap memakai warna shiba *black and tan* (arang dengan aksen cokelat muda).
enum ShibaPose { peek, peekHappy, avatar, sit, sleepy, celebrate }

class _Coat {
  const _Coat({
    required this.coat,
    required this.coatStroke,
    required this.cream,
    required this.creamStroke,
    required this.innerEar,
    required this.blush,
    required this.ink,
    required this.brow,
  });

  final String coat;
  final String coatStroke;
  final String cream;
  final String creamStroke;
  final String innerEar;
  final String blush;
  final String ink;
  final String brow;
}

class ShibaArt {
  static const _light = _Coat(
    coat: '#FFCFA0',
    coatStroke: '#F6B985',
    cream: '#FFF8EE',
    creamStroke: '#F2CDAE',
    innerEar: '#FFDDD8',
    blush: '#FFB8C6',
    ink: '#4A3A3C',
    brow: '#FFF8EE',
  );

  // Black and tan: badan arang hangat, pipi/dada/alis cokelat muda.
  static const _dark = _Coat(
    coat: '#5C4A44',
    coatStroke: '#3E312D',
    cream: '#EBCBA0',
    creamStroke: '#C9A77C',
    innerEar: '#B98A74',
    blush: '#FF9FB0',
    ink: '#1B1513',
    brow: '#E2B27C',
  );

  /// Rasio tinggi/lebar tiap pose, untuk menghitung ukuran widget.
  static double aspect(ShibaPose pose) {
    switch (pose) {
      case ShibaPose.peek:
      case ShibaPose.peekHappy:
        return 1.0;
      case ShibaPose.avatar:
        return 104 / 108;
      case ShibaPose.sit:
      case ShibaPose.sleepy:
      case ShibaPose.celebrate:
        return 150 / 160;
    }
  }

  static String svg(ShibaPose pose, {bool dark = false}) {
    final c = dark ? _dark : _light;
    switch (pose) {
      case ShibaPose.peek:
        return _wrap('26 6 108 108', _head(c, happy: false) + _frontPaws(c));
      case ShibaPose.peekHappy:
        return _wrap('26 6 108 108', _head(c, happy: true) + _frontPaws(c));
      case ShibaPose.avatar:
        return _wrap('26 6 108 104', _head(c, happy: false));
      case ShibaPose.sit:
        return _wrap('0 0 160 150', _body(c) + _head(c, happy: false) + _sitPaws(c));
      case ShibaPose.sleepy:
        return _wrap(
          '0 0 160 150',
          _body(c) + _head(c, sleepy: true) + _sitPaws(c) + _zzz(dark),
        );
      case ShibaPose.celebrate:
        return _wrap(
          '0 0 160 150',
          _confetti() +
              _body(c) +
              _head(c, happy: true, openMouth: true) +
              _raisedPaws(c) +
              _sitPaws(c),
        );
    }
  }

  static String _wrap(String viewBox, String inner) =>
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="$viewBox">$inner</svg>';

  static String _body(_Coat c) =>
      '<path d="M110 126C142 130 154 102 138 90C150 108 132 118 108 114Z" fill="${c.coat}" stroke="${c.coatStroke}" stroke-width="1.5" stroke-linejoin="round"/>'
      '<ellipse cx="80" cy="118" rx="36" ry="30" fill="${c.coat}" stroke="${c.coatStroke}" stroke-width="1.5"/>'
      '<ellipse cx="80" cy="124" rx="21" ry="24" fill="${c.cream}"/>';

  static String _sitPaws(_Coat c) =>
      '<ellipse cx="66" cy="144" rx="10" ry="6.5" fill="${c.cream}" stroke="${c.creamStroke}" stroke-width="1.5"/>'
      '<ellipse cx="94" cy="144" rx="10" ry="6.5" fill="${c.cream}" stroke="${c.creamStroke}" stroke-width="1.5"/>';

  static String _frontPaws(_Coat c) =>
      '<ellipse cx="56" cy="107" rx="12" ry="7.5" fill="${c.cream}" stroke="${c.creamStroke}" stroke-width="1.5"/>'
      '<ellipse cx="104" cy="107" rx="12" ry="7.5" fill="${c.cream}" stroke="${c.creamStroke}" stroke-width="1.5"/>';

  static String _raisedPaws(_Coat c) =>
      '<ellipse cx="28" cy="100" rx="8" ry="13" fill="${c.cream}" stroke="${c.creamStroke}" stroke-width="1.5" transform="rotate(-25 28 100)"/>'
      '<ellipse cx="132" cy="100" rx="8" ry="13" fill="${c.cream}" stroke="${c.creamStroke}" stroke-width="1.5" transform="rotate(25 132 100)"/>';

  static String _zzz(bool dark) {
    final fill = dark ? '#E2B27C' : '#D9A066';
    // Digambar dengan path (flutter_svg tidak menampilkan elemen <text>).
    return '<path d="M119 17h10l-10 11h10" fill="none" stroke="$fill" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M135 6h7l-7 8h7" fill="none" stroke="$fill" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>';
  }

  static String _confetti() =>
      '<rect x="12" y="20" width="8" height="8" rx="2" fill="#FFA9C2" transform="rotate(20 16 24)"/>'
      '<rect x="140" y="26" width="8" height="8" rx="2" fill="#FFC48F" transform="rotate(-25 144 30)"/>'
      '<circle cx="22" cy="60" r="4" fill="#FFD98A"/>'
      '<circle cx="142" cy="64" r="4" fill="#FFB8C6"/>';

  static String _head(
    _Coat c, {
    bool happy = false,
    bool sleepy = false,
    bool openMouth = false,
  }) {
    final String eyes;
    if (sleepy) {
      eyes =
          '<path d="M52 68Q60 75 68 68M92 68Q100 75 108 68" stroke="${c.ink}" stroke-width="2.6" fill="none" stroke-linecap="round"/>';
    } else if (happy) {
      eyes =
          '<path d="M52 68Q60 57 68 68M92 68Q100 57 108 68" stroke="${c.ink}" stroke-width="2.8" fill="none" stroke-linecap="round"/>';
    } else {
      eyes =
          '<ellipse cx="60" cy="64" rx="5.5" ry="6.5" fill="${c.ink}"/><ellipse cx="100" cy="64" rx="5.5" ry="6.5" fill="${c.ink}"/>'
          '<circle cx="62" cy="61.5" r="2.2" fill="#fff"/><circle cx="102" cy="61.5" r="2.2" fill="#fff"/>'
          '<circle cx="58.5" cy="67" r="1" fill="#fff"/><circle cx="98.5" cy="67" r="1" fill="#fff"/>';
    }
    final String mouth = openMouth
        ? '<path d="M71 85Q80 102 89 85Z" fill="#FF9AA8" stroke="${c.ink}" stroke-width="2" stroke-linejoin="round"/>'
        : '<path d="M80 83V87M73 88Q76.5 93 80 87Q83.5 93 87 88" stroke="${c.ink}" stroke-width="2" fill="none" stroke-linecap="round"/>';
    return '<path d="M36 52Q28 16 42 10Q50 10 70 28Z" fill="${c.coat}" stroke="${c.coatStroke}" stroke-width="1.5" stroke-linejoin="round"/>'
        '<path d="M124 52Q132 16 118 10Q110 10 90 28Z" fill="${c.coat}" stroke="${c.coatStroke}" stroke-width="1.5" stroke-linejoin="round"/>'
        '<path d="M42 44Q38 24 45 18Q51 19 62 30Z" fill="${c.innerEar}"/>'
        '<path d="M118 44Q122 24 115 18Q109 19 98 30Z" fill="${c.innerEar}"/>'
        '<ellipse cx="80" cy="66" rx="50" ry="38" fill="${c.coat}" stroke="${c.coatStroke}" stroke-width="1.5"/>'
        '<path d="M32 70C30 88 46 104 64 105C72 108 88 108 96 105C114 104 130 88 128 70C114 80 100 76 80 78C60 76 46 80 32 70Z" fill="${c.cream}"/>'
        '<ellipse cx="60" cy="53" rx="3.5" ry="2.2" fill="${c.brow}"/><ellipse cx="100" cy="53" rx="3.5" ry="2.2" fill="${c.brow}"/>'
        '$eyes'
        '<ellipse cx="80" cy="79" rx="5" ry="3.6" fill="${c.ink}"/>'
        '$mouth'
        '<ellipse cx="46" cy="80" rx="6" ry="3.8" fill="${c.blush}" opacity=".7"/><ellipse cx="114" cy="80" rx="6" ry="3.8" fill="${c.blush}" opacity=".7"/>';
  }
}
