/// Gambar maskot shiba inu FinLix sebagai string SVG (digambar sendiri, bukan tiruan karakter mana pun).
///
/// Satu desain dipakai di semua layar, hanya pose dan ekspresinya yang berbeda:
/// - [ShibaPose.peek]/[ShibaPose.peekHappy]/[ShibaPose.peekWorried]/[ShibaPose.peekSleepy]: kepala + dua
///   cakar, untuk mengintip di atas kartu (ekspresi mengikuti mood, lihat `ShibaMoodEngine`).
/// - [ShibaPose.avatar]: kepala saja (tanpa cakar), untuk lingkaran avatar.
/// - [ShibaPose.sit]/[ShibaPose.sleepy]/[ShibaPose.celebrate]: badan penuh duduk.
///
/// Mode gelap memakai warna shiba *black and tan* (arang dengan aksen cokelat muda).
enum ShibaPose { peek, peekHappy, peekWorried, peekSleepy, avatar, sit, sleepy, celebrate }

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

/// Lapisan SVG shiba badan penuh (urutan gambar: ekor, badan, kepala, kaki depan).
class ShibaParts {
  const ShibaParts({
    required this.tail,
    required this.torso,
    required this.head,
    required this.front,
  });

  final String tail;
  final String torso;
  final String head;
  final String front;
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
      case ShibaPose.peekWorried:
      case ShibaPose.peekSleepy:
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
      case ShibaPose.peekWorried:
        return _wrap(
          '26 6 108 108',
          _head(c, worried: true) + _frontPaws(c) + _sweat(),
        );
      case ShibaPose.peekSleepy:
        return _wrap('26 6 108 108', _head(c, sleepy: true) + _frontPaws(c) + _zzzSmall(dark));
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

  static String _body(_Coat c) => _tail(c) + _torso(c);

  static String _tail(_Coat c) =>
      '<path d="M110 126C142 130 154 102 138 90C150 108 132 118 108 114Z" fill="${c.coat}" stroke="${c.coatStroke}" stroke-width="1.5" stroke-linejoin="round"/>';

  static String _torso(_Coat c) =>
      '<ellipse cx="80" cy="118" rx="36" ry="30" fill="${c.coat}" stroke="${c.coatStroke}" stroke-width="1.5"/>'
      '<ellipse cx="80" cy="124" rx="21" ry="24" fill="${c.cream}"/>';

  /// Apakah pose ini badan penuh (bisa dipecah jadi lapisan ekor/badan/kepala/kaki).
  static bool isFullBody(ShibaPose pose) =>
      pose == ShibaPose.sit || pose == ShibaPose.sleepy || pose == ShibaPose.celebrate;

  /// Pose badan penuh dipecah jadi empat lapisan SVG berukuran sama (viewBox 160x150) supaya
  /// ekor dan kepala bisa digerakkan sendiri-sendiri. Pose lain: null.
  static ShibaParts? parts(ShibaPose pose, {bool dark = false}) {
    if (!isFullBody(pose)) return null;
    final c = dark ? _dark : _light;
    const vb = '0 0 160 150';
    switch (pose) {
      case ShibaPose.sit:
        return ShibaParts(
          tail: _wrap(vb, _tail(c)),
          torso: _wrap(vb, _torso(c)),
          head: _wrap(vb, _head(c, happy: false)),
          front: _wrap(vb, _sitPaws(c)),
        );
      case ShibaPose.sleepy:
        return ShibaParts(
          tail: _wrap(vb, _tail(c)),
          torso: _wrap(vb, _torso(c)),
          head: _wrap(vb, _head(c, sleepy: true)),
          front: _wrap(vb, _sitPaws(c)),
        );
      case ShibaPose.celebrate:
        return ShibaParts(
          tail: _wrap(vb, _tail(c)),
          torso: _wrap(vb, _confetti() + _torso(c)),
          head: _wrap(vb, _head(c, happy: true, openMouth: true)),
          front: _wrap(vb, _raisedPaws(c) + _sitPaws(c)),
        );
      default:
        return null;
    }
  }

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

  /// 'zZ' kecil di dalam kotak pandang pose mengintip.
  static String _zzzSmall(bool dark) {
    final fill = dark ? '#E2B27C' : '#D9A066';
    return '<path d="M112 14h7l-7 8h7" fill="none" stroke="$fill" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M123 8h5l-5 6h5" fill="none" stroke="$fill" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>';
  }

  /// Setetes keringat biru di samping kepala (cemas).
  static String _sweat() =>
      '<path d="M121 36Q127 46 124 50Q120 53 117 50Q115 46 121 36Z" fill="#A9D8F5" stroke="#7FB9DE" stroke-width="1.2"/>'
      '<ellipse cx="119.6" cy="47" rx="1.2" ry="1.8" fill="#fff" opacity=".8"/>';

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
    bool worried = false,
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
    final String mouth = worried
        ? '<path d="M80 83V86M72 91Q76 87 80 90Q84 93 88 89" stroke="${c.ink}" stroke-width="2" fill="none" stroke-linecap="round"/>'
        : openMouth
        ? '<path d="M71 85Q80 102 89 85Z" fill="#FF9AA8" stroke="${c.ink}" stroke-width="2" stroke-linejoin="round"/>'
        : '<path d="M80 83V87M73 88Q76.5 93 80 87Q83.5 93 87 88" stroke="${c.ink}" stroke-width="2" fill="none" stroke-linecap="round"/>';
    return '<path d="M36 52Q28 16 42 10Q50 10 70 28Z" fill="${c.coat}" stroke="${c.coatStroke}" stroke-width="1.5" stroke-linejoin="round"/>'
        '<path d="M124 52Q132 16 118 10Q110 10 90 28Z" fill="${c.coat}" stroke="${c.coatStroke}" stroke-width="1.5" stroke-linejoin="round"/>'
        '<path d="M42 44Q38 24 45 18Q51 19 62 30Z" fill="${c.innerEar}"/>'
        '<path d="M118 44Q122 24 115 18Q109 19 98 30Z" fill="${c.innerEar}"/>'
        '<ellipse cx="80" cy="66" rx="50" ry="38" fill="${c.coat}" stroke="${c.coatStroke}" stroke-width="1.5"/>'
        '<path d="M32 70C30 88 46 104 64 105C72 108 88 108 96 105C114 104 130 88 128 70C114 80 100 76 80 78C60 76 46 80 32 70Z" fill="${c.cream}"/>'
        '${worried ? '<ellipse cx="60" cy="52" rx="3.8" ry="2" fill="${c.brow}" transform="rotate(-22 60 52)"/><ellipse cx="100" cy="52" rx="3.8" ry="2" fill="${c.brow}" transform="rotate(22 100 52)"/>' : '<ellipse cx="60" cy="53" rx="3.5" ry="2.2" fill="${c.brow}"/><ellipse cx="100" cy="53" rx="3.5" ry="2.2" fill="${c.brow}"/>'}'
        '$eyes'
        '<ellipse cx="80" cy="79" rx="5" ry="3.6" fill="${c.ink}"/>'
        '$mouth'
        '<ellipse cx="46" cy="80" rx="6" ry="3.8" fill="${c.blush}" opacity=".7"/><ellipse cx="114" cy="80" rx="6" ry="3.8" fill="${c.blush}" opacity=".7"/>';
  }

  // ---------------------------------------------------------------------------------------------
  // Shiba tampak samping (menghadap kanan) untuk animasi berjalan. Semua lapisan memakai viewBox
  // yang sama (230x160) supaya bisa ditumpuk dan diputar di titik sendi masing-masing.
  // ---------------------------------------------------------------------------------------------

  /// Rasio tinggi/lebar gambar tampak samping.
  static const double walkAspect = 160 / 230;

  /// Titik sendi (koordinat viewBox 230x160) untuk memutar bagian tubuh.
  static const double walkHipY = 98;
  static const double walkKneeY = 121;
  static const double walkTailPivotX = 54;
  static const double walkTailPivotY = 80;
  static const double walkHeadPivotX = 140;
  static const double walkHeadPivotY = 70;

  /// Posisi x pinggul: kaki belakang jauh, depan jauh, belakang dekat, depan dekat.
  static const List<double> walkLegX = [68, 138, 86, 152];

  static String _walkWrap(String inner) =>
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 230 160">$inner</svg>';

  static String walkShadow({bool dark = false}) => _walkWrap(
        '<ellipse cx="112" cy="152" rx="70" ry="5" fill="${dark ? 'rgba(0,0,0,0.32)' : 'rgba(120,80,60,0.14)'}"/>',
      );

  static String walkTail({bool dark = false}) {
    final c = dark ? _dark : _light;
    const d = 'M62 76C36 78 30 48 48 40C64 34 80 46 70 58C64 64 56 58 60 52';
    return _walkWrap(
      '<path d="$d" fill="none" stroke="${c.coatStroke}" stroke-width="19" stroke-linecap="round" stroke-linejoin="round"/>'
      '<path d="$d" fill="none" stroke="${c.coat}" stroke-width="15" stroke-linecap="round" stroke-linejoin="round"/>'
      '<path d="M44 66C40 56 44 50 50 46" fill="none" stroke="${c.cream}" stroke-width="5" stroke-linecap="round" opacity="0.9"/>',
    );
  }

  static String walkTorso({bool dark = false}) {
    final c = dark ? _dark : _light;
    return _walkWrap(
      '<path d="M54 74C58 56 92 52 116 56C140 58 156 70 156 90C156 108 134 114 110 114C82 114 56 110 53 90C52 84 53 78 54 74Z" fill="${c.coat}" stroke="${c.coatStroke}" stroke-width="1.5" stroke-linejoin="round"/>'
      '<path d="M96 112C116 116 146 112 152 98C154 108 140 116 118 116C106 116 98 115 96 112Z" fill="${c.cream}"/>'
      '<ellipse cx="148" cy="92" rx="9" ry="17" fill="${c.cream}" opacity="0.95"/>',
    );
  }

  static String walkHead({bool dark = false}) {
    final c = dark ? _dark : _light;
    final farEar = dark ? '#4A3B36' : '#F0BC8C';
    final farEarStroke = dark ? '#33271F' : '#E4A877';
    return _walkWrap(
      '<path d="M146 40L151 8L172 34Z" fill="$farEar" stroke="$farEarStroke" stroke-width="1.5" stroke-linejoin="round"/>'
      '<path d="M140 62C138 40 156 30 172 34C184 38 192 48 204 56C210 60 210 68 202 71C192 74 182 76 172 78C154 82 142 76 140 62Z" fill="${c.coat}" stroke="${c.coatStroke}" stroke-width="1.5" stroke-linejoin="round"/>'
      '<path d="M160 76C168 70 178 66 190 64C198 62 206 62 207 66C208 70 202 72 196 73C186 75 176 77 166 80Z" fill="${c.cream}"/>'
      '<path d="M150 70C156 78 168 80 174 78C168 72 160 70 150 70Z" fill="${c.cream}"/>'
      '<path d="M158 36L171 4L187 40Z" fill="${c.coat}" stroke="${c.coatStroke}" stroke-width="1.5" stroke-linejoin="round"/>'
      '<path d="M165 33L171 13L180 35Z" fill="${c.innerEar}"/>'
      '<ellipse cx="184" cy="49" rx="3.2" ry="1.9" fill="${c.brow}"/>'
      '<ellipse cx="184" cy="57" rx="4.2" ry="5.2" fill="${c.ink}"/><circle cx="185.7" cy="55" r="1.7" fill="#fff"/>'
      '<ellipse cx="207" cy="60" rx="4.8" ry="3.6" fill="${c.ink}"/>'
      '<ellipse cx="205.6" cy="58.4" rx="2" ry="1" fill="#fff" opacity="0.55"/>'
      '<path d="M196 72Q201 77 207 72" stroke="${c.ink}" stroke-width="2" fill="none" stroke-linecap="round"/>'
      '<ellipse cx="172" cy="68" rx="5.5" ry="3.4" fill="${c.blush}" opacity="0.7"/>',
    );
  }

  /// Paha (tanpa garis, menyatu dengan badan). [far] = kaki sisi jauh, sedikit lebih gelap.
  static String walkThigh(double x, {bool far = false, bool dark = false}) {
    final col = _walkLegColors(far: far, dark: dark).$1;
    final x0 = x - 12, x1 = x + 12;
    return _walkWrap(
      '<path d="M$x0 98C$x0 86 $x1 86 $x1 98C${x + 11} 108 ${x + 7} 113 ${x + 5} 120Q$x 128 ${x - 5} 120C${x - 7} 113 ${x - 11} 108 $x0 98Z" fill="$col"/>',
    );
  }

  /// Betis + kaos kaki putih.
  static String walkShin(double x, {bool far = false, bool dark = false}) {
    final (col, stroke, sock, sockStroke) = _walkLegColors(far: far, dark: dark);
    return _walkWrap(
      '<path d="M${x - 5} 116L${x + 5} 116L${x + 6} 142Q${x + 8} 148 ${x + 3} 148L${x - 4} 148Q${x - 8} 148 ${x - 6} 142Z" fill="$col" stroke="$stroke" stroke-width="1.5" stroke-linejoin="round"/>'
      '<path d="M${x - 6} 131L${x + 6} 131L${x + 6} 142Q${x + 8} 148 ${x + 3} 148L${x - 4} 148Q${x - 8} 148 ${x - 6} 142Z" fill="$sock" stroke="$sockStroke" stroke-width="1.5" stroke-linejoin="round"/>',
    );
  }

  static (String, String, String, String) _walkLegColors({required bool far, required bool dark}) {
    final c = dark ? _dark : _light;
    if (!far) return (c.coat, c.coatStroke, c.cream, c.creamStroke);
    return dark
        ? ('#4A3B36', '#33271F', '#B89A74', c.creamStroke)
        : ('#F0BC8C', '#E4A877', '#F6E2CE', c.creamStroke);
  }
}
