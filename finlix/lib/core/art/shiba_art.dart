import 'package:flutter/foundation.dart' show Listenable, ValueNotifier;
import 'package:flutter/painting.dart' show Alignment;
import '../logic/shiba_outfit.dart';
import 'shiba_look.dart';

export '../logic/shiba_outfit.dart';

/// Gambar maskot shiba inu FinLix sebagai string SVG (digambar sendiri, bukan tiruan karakter mana pun).
/// Model kedua (22 Des 2026): topeng krem, titik alis, pipi mengembang, kalung berliontin koin.
///
/// Satu desain dipakai di semua layar, hanya pose dan ekspresinya yang berbeda:
/// - [ShibaPose.peek]/[ShibaPose.peekHappy]/[ShibaPose.peekWorried]/[ShibaPose.peekSleepy]: kepala + dua
///   cakar, untuk mengintip di atas kartu (ekspresi mengikuti mood, lihat `ShibaMoodEngine`).
/// - [ShibaPose.peekHide]: menutup mata dengan dua cakar (layar kunci, saat PIN diketik).
/// - [ShibaPose.avatar]: kepala saja (tanpa cakar), untuk lingkaran avatar.
/// - [ShibaPose.sit]/[ShibaPose.sleepy]: badan penuh duduk.
/// - [ShibaPose.yawn]: duduk menguap (pagi hari).
/// - [ShibaPose.happy]: duduk tertawa dengan lidah sedikit keluar (menyapa).
/// - [ShibaPose.celebrate]: sama dengan happy, ditambah konfeti. Kaki depan selalu di tanah:
///   anjing menunjukkan senang dengan ekor dan kepala miring, bukan mengangkat tangan.
///
/// Shiba yang berjalan (tampak samping) ada di `shiba_walk.dart`, pose adegan di `shiba_scene_art.dart`.
/// Warna bulu dan pakaiannya dari [ShibaLook]; tanpa pilihan sendiri, mode gelap memakai bulu hitam.
enum ShibaPose { peek, peekHappy, peekWorried, peekSleepy, peekHide, avatar, sit, sleepy, yawn, happy, celebrate }

/// Lapisan SVG shiba badan penuh (urutan gambar: ekor, badan, kepala).
class ShibaParts {
  const ShibaParts({required this.tail, required this.torso, required this.head});

  final String tail;
  final String torso;
  final String head;
}

enum _Face { calm, happy, joy, sleepy, yawn, worried }

class ShibaArt {
  /// Setelan yang dipilih di halaman shiba.
  static final ValueNotifier<ShibaOutfit> outfit = ValueNotifier<ShibaOutfit>(const ShibaOutfit());

  /// Hiasan kepala hari spesial (mis. 'band' saat 17 Agustus); mengganti topi selama terisi.
  static final ValueNotifier<String?> special = ValueNotifier<String?>(null);

  /// Setelan yang benar-benar tampil saat ini.
  static ShibaOutfit get worn {
    final hat = special.value;
    return hat == null ? outfit.value : outfit.value.wear(WearSlot.head, hat);
  }

  /// Berubah setiap kali [worn] mungkin berubah.
  static final Listenable wearing = Listenable.merge([outfit, special]);

  static ShibaLook look({required bool dark, ShibaOutfit? outfit}) =>
      ShibaLook(outfit ?? worn, dark: dark);

  static const String _fullBox = '0 0 200 214';
  static const String _peekBox = '16 4 168 168';
  static const String _avatarBox = '9 2 182 180';

  /// Titik putar ekor dan leher pada pose badan penuh (relatif terhadap kotak gambar).
  static const Alignment tailPivot = Alignment(134 / 200 * 2 - 1, 198 / 214 * 2 - 1);
  static const Alignment headPivot = Alignment(0, 124 / 214 * 2 - 1);

  /// Rasio tinggi/lebar tiap pose, untuk menghitung ukuran widget.
  static double aspect(ShibaPose pose) {
    if (isFullBody(pose)) return 214 / 200;
    return pose == ShibaPose.avatar ? 180 / 182 : 1.0;
  }

  /// Apakah pose ini badan penuh (bisa dipecah jadi lapisan ekor/badan/kepala).
  static bool isFullBody(ShibaPose pose) =>
      pose == ShibaPose.sit ||
      pose == ShibaPose.sleepy ||
      pose == ShibaPose.yawn ||
      isJoyful(pose);

  /// Pose senang: ekor lebih cepat dan kepala sering dimiringkan.
  static bool isJoyful(ShibaPose pose) =>
      pose == ShibaPose.happy || pose == ShibaPose.celebrate;

  /// Gambar utuh satu pose. [outfit] bawaan: setelan yang sedang dipakai.
  static String svg(ShibaPose pose, {bool dark = false, ShibaOutfit? outfit}) {
    final look = ShibaArt.look(dark: dark, outfit: outfit), c = look.c;
    return switch (pose) {
      ShibaPose.peek => _wrap(_peekBox, _head(look, _Face.calm) + _peekPaws(c)),
      ShibaPose.peekHappy => _wrap(_peekBox, _head(look, _Face.happy) + _peekPaws(c)),
      ShibaPose.peekWorried => _wrap(_peekBox, _head(look, _Face.worried) + _peekPaws(c) + _sweat),
      ShibaPose.peekSleepy => _wrap(_peekBox, _head(look, _Face.sleepy) + _peekPaws(c) + _zzzSmall(c)),
      ShibaPose.peekHide =>
        _wrap(_peekBox, _head(look, _Face.calm) + _hidingPaws(c)),
      ShibaPose.avatar => _wrap(_avatarBox, _head(look, _Face.calm)),
      ShibaPose.sit => _wrap(_fullBox, _tail(c) + _sitTorso(look) + _bodyHead(look, _Face.calm)),
      ShibaPose.sleepy =>
        _wrap(_fullBox, _tail(c) + _sitTorso(look) + _bodyHead(look, _Face.sleepy) + _zzz(c)),
      ShibaPose.yawn => _wrap(_fullBox, _tail(c) + _sitTorso(look) + _bodyHead(look, _Face.yawn)),
      ShibaPose.happy => _wrap(_fullBox, _tail(c) + _sitTorso(look) + _bodyHead(look, _Face.joy)),
      ShibaPose.celebrate =>
        _wrap(_fullBox, _confetti + _tail(c) + _sitTorso(look) + _bodyHead(look, _Face.joy)),
    };
  }

  /// Pose badan penuh dipecah jadi tiga lapisan SVG berukuran sama supaya ekor dan kepala bisa
  /// digerakkan sendiri-sendiri (di [tailPivot] dan [headPivot]). Pose lain: null.
  static ShibaParts? parts(ShibaPose pose, {bool dark = false, ShibaOutfit? outfit}) {
    if (!isFullBody(pose)) return null;
    final look = ShibaArt.look(dark: dark, outfit: outfit), c = look.c;
    final face = isJoyful(pose)
        ? _Face.joy
        : switch (pose) {
            ShibaPose.sleepy => _Face.sleepy,
            ShibaPose.yawn => _Face.yawn,
            _ => _Face.calm,
          };
    return ShibaParts(
      tail: _wrap(_fullBox, _tail(c)),
      torso: _wrap(_fullBox, (pose == ShibaPose.celebrate ? _confetti : '') + _sitTorso(look)),
      head: _wrap(_fullBox, _bodyHead(look, face)),
    );
  }

  static String _wrap(String viewBox, String inner) =>
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="$viewBox">$inner</svg>';

  /// Kepala pada ukuran dan posisi untuk badan penuh.
  static String _bodyHead(ShibaLook look, _Face face) =>
      '<g transform="translate(14 -10) scale(0.86)">${_head(look, face)}</g>';

  /// Potongan dekat satu bagian tubuh, untuk ubin pilihan di halaman shiba.
  static String closeUp(WearSlot slot, ShibaOutfit outfit, {bool dark = false}) {
    final look = ShibaLook(outfit, dark: dark);
    return switch (slot) {
      WearSlot.head || WearSlot.eye => _wrap('4 -6 192 178', _head(look, _Face.calm)),
      WearSlot.coat => _wrap('4 -6 192 178', _head(look, _Face.happy)),
      WearSlot.neck => _wrap('40 104 124 112', _sitTorso(look)),
      WearSlot.top => _wrap('36 104 132 114', _sitTorso(look)),
      WearSlot.feet => _wrap('50 134 100 82', _sitTorso(look)),
    };
  }

  static String _head(ShibaLook look, _Face face) {
    final c = look.c;
    final eyes = switch (face) {
      _Face.happy || _Face.joy =>
          '<path d="M59 98Q69 84 79 98" fill="none" stroke="${c.ink}" stroke-width="4.4" stroke-linecap="round"/>'
          '<g transform="translate(200 0) scale(-1 1)">'
          '<path d="M59 98Q69 84 79 98" fill="none" stroke="${c.ink}" stroke-width="4.4" stroke-linecap="round"/>'
          '</g>',
      _Face.sleepy || _Face.yawn =>
          '<path d="M59 94Q69 103 79 94" fill="none" stroke="${c.ink}" stroke-width="4" stroke-linecap="round"/>'
          '<g transform="translate(200 0) scale(-1 1)">'
          '<path d="M59 94Q69 103 79 94" fill="none" stroke="${c.ink}" stroke-width="4" stroke-linecap="round"/>'
          '</g>',
      _ =>
          '<ellipse cx="69" cy="95" rx="6.8" ry="8" fill="${c.ink}"/>'
          '<circle cx="71.6" cy="91.800" r="2.8" fill="#fff"/>'
          '<circle cx="67" cy="98.500" r="1.3" fill="#fff"/>'
          '<g transform="translate(200 0) scale(-1 1)">'
          '<ellipse cx="69" cy="95" rx="6.8" ry="8" fill="${c.ink}"/>'
          '<circle cx="66.4" cy="91.800" r="2.8" fill="#fff"/>'
          '<circle cx="71" cy="98.500" r="1.3" fill="#fff"/>'
          '</g>',
    };
    final mouth = switch (face) {
      _Face.happy || _Face.joy =>
          '<path d="M86 129Q93 134 100 129Q107 134 114 129C115 142 109 150 100 150C91 150 85 142 86 129Z" fill="#8A3B40"/>'
          '<path d="M91 142Q100 134 109 142Q106 150 100 150Q94 150 91 142Z" fill="#FF8F9C"/>'
          '<path d="M100 124V129M84 128Q93 136 100 129Q107 136 116 128" fill="none" stroke="${c.ink}" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>'
          '${face == _Face.joy ? _tongue : ''}',
      _Face.yawn =>
          '<path d="M86 131C88 124 112 124 114 131C119 146 113 160 100 160C87 160 81 146 86 131Z" fill="#8A3B40" stroke="${c.ink}" stroke-width="2.6"/>'
          '<path d="M89.5 150C92 142 108 142 110.5 150C108 157 104 158.5 100 158.5C96 158.5 92 157 89.5 150Z" fill="#FF8F9C"/>',
      _Face.worried =>
          '<path d="M100 125V129M88 136Q94 130 100 134Q106 138 112 132" fill="none" stroke="${c.ink}" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>',
      _ =>
          '<path d="M100 125V130M86 130Q93 139 100 130Q107 139 114 130" fill="none" stroke="${c.ink}" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>',
    };
    final brows = face == _Face.worried ? _worriedBrows(c) : _brows(c);
    return '${_skull(c)}$brows$eyes${_nose(c)}$mouth${look.headFrontSvg}';
  }

  /// Telinga, wajah, dan topeng krem.
  static String _skull(ShibaCoat c) =>
      '<path d="M41 86C32 58 33 32 41 19C45 13 53 14 58 19C71 31 83 41 92 50C70 53 53 66 41 86Z" fill="${c.coat}" stroke="${c.line}" stroke-width="2" stroke-linejoin="round"/>'
      '<path d="M49 68C43 50 44 36 48 30C51 27 54 28 57 31C65 39 72 45 78 50C66 53 56 59 49 68Z" fill="${c.ear}"/>'
      '<g transform="translate(200 0) scale(-1 1)">'
      '<path d="M41 86C32 58 33 32 41 19C45 13 53 14 58 19C71 31 83 41 92 50C70 53 53 66 41 86Z" fill="${c.coat}" stroke="${c.line}" stroke-width="2" stroke-linejoin="round"/>'
      '<path d="M49 68C43 50 44 36 48 30C51 27 54 28 57 31C65 39 72 45 78 50C66 53 56 59 49 68Z" fill="${c.ear}"/>'
      '</g>'
      '<path d="M100 42C125 42 146 52 156 74C162 88 169 100 174 116C176 122 171 125 164 125C160 149 134 167 100 167C66 167 40 149 36 125C29 125 24 122 26 116C31 100 38 88 44 74C54 52 75 42 100 42Z" fill="${c.coat}"/>'
      '<path d="M27.2 112.4C38.7 99.6 50.1 99.5 60.0 107.0C70 114 80 112 86 104C90 99 95 97 100 97C105 97 110 99 114 104C120 112 130 114 140 107C149.9 99.5 161.3 99.6 172.8 112.4C173.2 113.6 173.6 114.8 174.0 116.0C176 122 171 125 164 125C160 149 134 167 100 167C66 167 40 149 36 125C29 125 24 122 26 116C26.4 114.8 26.8 113.6 27.2 112.4Z" fill="${c.cream}"/>'
      '<path d="M100 42C125 42 146 52 156 74C162 88 169 100 174 116C176 122 171 125 164 125C160 149 134 167 100 167C66 167 40 149 36 125C29 125 24 122 26 116C31 100 38 88 44 74C54 52 75 42 100 42Z" fill="none" stroke="${c.line}" stroke-width="2" stroke-linejoin="round"/>';

  static String _brows(ShibaCoat c) =>
      '<ellipse cx="72" cy="74" rx="6.500" ry="4.2" fill="${c.brow}" transform="rotate(16 72 74)"/>'
      '<g transform="translate(200 0) scale(-1 1)">'
      '<ellipse cx="72" cy="74" rx="6.500" ry="4.2" fill="${c.brow}" transform="rotate(16 72 74)"/>'
      '</g>';

  /// Alis cemas: miring ke luar.
  static String _worriedBrows(ShibaCoat c) =>
      '<ellipse cx="72" cy="74" rx="6.500" ry="4.2" fill="${c.brow}" transform="rotate(-28 72 74)"/>'
      '<g transform="translate(200 0) scale(-1 1)">'
      '<ellipse cx="72" cy="74" rx="6.500" ry="4.2" fill="${c.brow}" transform="rotate(-28 72 74)"/>'
      '</g>';

  /// Rona pipi dan hidung.
  static String _nose(ShibaCoat c) =>
      '<ellipse cx="50" cy="118" rx="9" ry="5.600" fill="${c.blush}" opacity=".6"/>'
      '<ellipse cx="150" cy="118" rx="9" ry="5.600" fill="${c.blush}" opacity=".6"/>'
      '<path d="M90 114C90 110 95 109 100 109C105 109 110 110 110 114C110 119 104 124 100 124C96 124 90 119 90 114Z" fill="${c.ink}"/>'
      '<ellipse cx="96.500" cy="112.500" rx="3.2" ry="1.500" fill="#fff" opacity=".5"/>';

  /// Dua cakar menutup mata.
  static String _hidingPaws(ShibaCoat c) => [
        for (final x in const [68, 132])
          '<path d="M${x - 20} 98C${x - 20} 80 ${x + 20} 80 ${x + 20} 98C${x + 20} 112 ${x - 20} 112 ${x - 20} 98Z" fill="${c.cream}" stroke="${c.line}" stroke-width="2"/>'
              '<path d="M${x - 6} 99v7M${x + 6} 99v7" stroke="${c.cline}" stroke-width="2.2" stroke-linecap="round"/>',
      ].join();

  static String _peekPaws(ShibaCoat c) =>
      '<path d="M36 158C36 140 76 140 76 158C76 172 36 172 36 158Z" fill="${c.cream}" stroke="${c.line}" stroke-width="2"/>'
      '<path d="M50 159v7M62 159v7" stroke="${c.cline}" stroke-width="2.2" stroke-linecap="round"/>'
      '<path d="M124 158C124 140 164 140 164 158C164 172 124 172 124 158Z" fill="${c.cream}" stroke="${c.line}" stroke-width="2"/>'
      '<path d="M138 159v7M150 159v7" stroke="${c.cline}" stroke-width="2.2" stroke-linecap="round"/>';

  static String _tail(ShibaCoat c) =>
      '<path d="M132 200C164 206 184 190 180 168C176 150 154 152 156 168" fill="none" stroke="${c.line}" stroke-width="25" stroke-linecap="round"/>'
      '<path d="M132 200C164 206 184 190 180 168C176 150 154 152 156 168" fill="none" stroke="${c.coat}" stroke-width="21" stroke-linecap="round"/>'
      '<path d="M171 178C172 166 164 162 160 168" fill="none" stroke="${c.cream}" stroke-width="8" stroke-linecap="round"/>';

  static const String _sitBody =
      'M100 112C132 112 150 146 152 180C153 202 142 209 100 209C58 209 47 202 48 180C50 146 68 112 100 112Z';

  /// Badan, dada, kaki depan, lalu baju, sepatu, dan hiasan leher.
  static String _sitTorso(ShibaLook look) {
    final c = look.c;
    return '<path d="$_sitBody" fill="${c.coat}" stroke="${c.line}" stroke-width="2"/>'
        '<path d="M100 128C122 128 130 150 128 176C127 194 116 202 100 202C84 202 73 194 72 176C70 150 78 128 100 128Z" fill="${c.cream}"/>'
        '<path d="M72 160C72 176 71 190 70 200C70 211 94 211 94 200C93 190 92 176 92 160" fill="${c.cream}"/>'
        '<path d="M69 200C69 192 95 192 95 200C95 212 69 212 69 200Z" fill="${c.cream}" stroke="${c.cline}" stroke-width="2"/>'
        '<path d="M108 160C108 176 107 190 106 200C106 211 130 211 130 200C129 190 128 176 128 160" fill="${c.cream}"/>'
        '<path d="M105 200C105 192 131 192 131 200C131 212 105 212 105 200Z" fill="${c.cream}" stroke="${c.cline}" stroke-width="2"/>'
        '${look.topFrontSvg(_sitBody)}${look.feetFrontSvg}${look.neckFrontSvg}';
  }

  /// Lidah kecil yang sedikit keluar dari mulut.
  static const String _tongue =
      '<path d="M91.500 142C91 150 93.500 155 100 155C106.500 155 109 150 108.500 142C104 138.500 96 138.500 91.500 142Z" fill="#FF8F9C" stroke="#E0707F" stroke-width="1.5"/>'
      '<path d="M100 143.500V148.500" stroke="#E0707F" stroke-width="1.6" stroke-linecap="round"/>';

  static const String _confetti =
      '<rect x="6" y="44" width="9" height="9" rx="2" fill="#FF9FB4" transform="rotate(20 10 48)"/>'
      '<rect x="184" y="58" width="9" height="9" rx="2" fill="#FFC48F" transform="rotate(-25 188 62)"/>'
      '<rect x="22" y="132" width="9" height="9" rx="2" fill="#CDB8EE" transform="rotate(35 26 136)"/>'
      '<circle cx="16" cy="92" r="4.5" fill="#FFD166"/>'
      '<circle cx="188" cy="112" r="4.5" fill="#A8D8C0"/>';

  /// "zZ" untuk gambar diam (digambar dengan path: flutter_svg tidak menampilkan elemen teks).
  static String _zzz(ShibaCoat c) =>
      '<path d="M160 34h15l-15 16h15M181 13h11l-11 12h11" fill="none" stroke="${c.coin2}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>';

  static String _zzzSmall(ShibaCoat c) =>
      '<path d="M154 24h11l-11 12h11M171 10h8l-8 9h8" fill="none" stroke="${c.coin2}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>';

  /// Setetes keringat (cemas).
  static const String _sweat =
      '<path d="M168 52C176 64 178 70 175 75C171 80 164 79 162 73C161 67 164 60 168 52Z" fill="#A9D8F5" stroke="#7FB9DE" stroke-width="2"/>';
}
