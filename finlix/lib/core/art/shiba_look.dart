import '../logic/shiba_outfit.dart';
import 'shiba_wear_art.dart';
import 'wear_shape.dart';

/// Palet bulu shiba (heksadesimal `#RRGGBB`).
class ShibaCoat {
  const ShibaCoat({
    required this.coat,
    required this.shade,
    required this.line,
    required this.cream,
    required this.cline,
    required this.ear,
    required this.ink,
    required this.blush,
    required this.brow,
    required this.col,
    required this.coin,
    required this.coin2,
  });

  /// Bulu utama.
  final String coat;
  /// Bulu sisi jauh / bayangan.
  final String shade;
  /// Garis tepi.
  final String line;
  /// Pipi, dada, kaki (urajiro).
  final String cream;
  /// Garis di atas bagian krem; kaki jauh.
  final String cline;
  /// Bagian dalam telinga.
  final String ear;
  /// Mata, hidung, mulut.
  final String ink;
  /// Rona pipi.
  final String blush;
  /// Titik alis.
  final String brow;
  /// Kalung.
  final String col;
  /// Liontin koin.
  final String coin;
  /// Garis koin.
  final String coin2;

  static const orange = ShibaCoat(
    coat: '#F8B26A',
    shade: '#EB9A50',
    line: '#D98A45',
    cream: '#FFF8EC',
    cline: '#EBC79E',
    ear: '#FFD9C9',
    ink: '#43302B',
    blush: '#FF9FA8',
    brow: '#FFF3DF',
    col: '#E8798A',
    coin: '#FFD166',
    coin2: '#E2A52E',
  );

  /// *Black and tan*: arang dengan aksen cokelat muda.
  static const black = ShibaCoat(
    coat: '#5F4B43',
    shade: '#4A3933',
    line: '#2F2420',
    cream: '#EFD0A6',
    cline: '#B99468',
    ear: '#B98672',
    ink: '#16100E',
    blush: '#F08C98',
    brow: '#E9BE86',
    col: '#D9687A',
    coin: '#FFD166',
    coin2: '#D19A2E',
  );

  static const creamy = ShibaCoat(
    coat: '#F7E3C4',
    shade: '#E8CDA6',
    line: '#C9A372',
    cream: '#FFFDF8',
    cline: '#E2CBAA',
    ear: '#FFD9C9',
    ink: '#43302B',
    blush: '#FF9FA8',
    brow: '#FFFDF8',
    col: '#E8798A',
    coin: '#FFD166',
    coin2: '#E2A52E',
  );

  static const red = ShibaCoat(
    coat: '#D9783F',
    shade: '#BF6230',
    line: '#A24E22',
    cream: '#FFF1DF',
    cline: '#E3B58F',
    ear: '#FFC9B4',
    ink: '#3A2620',
    blush: '#FF8F96',
    brow: '#FFE9D0',
    col: '#5DAE8B',
    coin: '#FFD166',
    coin2: '#E2A52E',
  );

  /// Palet untuk pilihan bulu [id] (`ShibaOutfit.coat`); 'auto' mengikuti tema.
  static ShibaCoat byId(String id, {required bool dark}) => switch (id) {
        'orange' => orange,
        'black' => black,
        'cream' => creamy,
        'red' => red,
        _ => dark ? black : orange,
      };
}

/// Tampilan shiba yang siap digambar: palet bulu ditambah pakaian, untuk semua pose.
///
/// Akhiran `Side` = tampak samping (kotak 270x200), `Curl` = meringkuk, `front` = tampak depan;
/// yang berakhiran `Svg` berupa potongan SVG.
class ShibaLook {
  ShibaLook(this.outfit, {required bool dark})
      : c = ShibaCoat.byId(outfit.coat, dark: dark),
        _top = ShibaWearArt.tops[outfit.top],
        _feet = ShibaWearArt.feet[outfit.feet];

  final ShibaOutfit outfit;
  final ShibaCoat c;

  final ({String base, String far, String line})? _top;
  final ({
    String? sock,
    String? sockFar,
    String paw,
    String pawFar,
    String line,
    String? sole,
  })? _feet;

  // Warna bulu, diteruskan supaya templat pose cukup memakai satu objek.
  String get coat => c.coat;
  String get shade => c.shade;
  String get line => c.line;
  String get cream => c.cream;
  String get cline => c.cline;
  String get ear => c.ear;
  String get ink => c.ink;
  String get blush => c.blush;
  String get brow => c.brow;

  // --- Kaki dan lengan baju; `Far` = kaki sisi jauh ---------------------------------------------

  String get sleeve => _top?.base ?? c.coat;
  String get sleeveFar => _top?.far ?? c.shade;
  String get sock => _feet?.sock ?? c.cream;
  String get sockFar => _feet?.sockFar ?? c.cline;
  String get paw => _feet?.paw ?? c.cream;
  String get pawFar => _feet?.pawFar ?? c.cline;
  String get pawLine => _feet?.line ?? c.line;

  /// Warna sol sepatu; null = tanpa sol.
  String? get sole => _feet?.sole;

  /// Sol sepatu yang menapak di ([x], [y]).
  String soleSvg(double x, double y) => sole == null
      ? ''
      : '<path d="M${x - 5} ${y - 1}H${x + 10}" fill="none" stroke="$sole" stroke-width="3" stroke-linecap="round"/>';

  // --- Tampak samping --------------------------------------------------------------------------

  static const String _collar = 'M157 84C166 97 180 103 195 101';
  static const String _hem = 'M108 40C100 80 100 120 108 160';

  /// Topi dan kacamata.
  late final List<WearShape> headSide = [
    ...?ShibaWearArt.sideEye[outfit.eye],
    ...?ShibaWearArt.sideHead[outfit.head],
  ];

  /// Yang melingkar di leher; bawaan: kalung.
  late final List<WearShape> neckSide = ShibaWearArt.sideNeck[outfit.neck] ??
      [WearShape(_collar, line: c.col, width: 8)];

  /// Yang menggantung dari leher; bawaan: tidak ada (liontin koin digambar terpisah).
  late final List<WearShape> hangSide = ShibaWearArt.sideHang[outfit.neck] ?? const [];

  bool get hasCollar => !ShibaWearArt.sideNeck.containsKey(outfit.neck);

  /// Kain baju; harus dipotong menurut bentuk badan.
  late final List<WearShape> topSide = _top == null
      ? const []
      : [
          WearShape('${_hem}L270 160L270 40Z', fill: _top.base),
          ...?ShibaWearArt.sideTop[outfit.top],
          WearShape(_hem, line: _top.line, width: 4),
        ];

  /// Motif di lengan baju kaki depan (menyambung dari badan); harus dipotong menurut kaki.
  late final List<WearShape> sleeveSide = switch (outfit.top) {
    'sweater' || 'batik' => ShibaWearArt.sideTop[outfit.top]!,
    _ => const [],
  };

  String get headSideSvg => headSide.svg;
  String get topSideSvg => topSide.svg;
  String get sleeveSideSvg =>
      sleeveSide.isEmpty ? '' : '<g clip-path="url(#bs)">${sleeveSide.svg}</g>';

  /// Leher pada kepala yang menunduk [degrees] derajat: bagian yang menggantung tetap ke bawah.
  String neckSideSvg(int degrees) => hangSide.isEmpty
      ? neckSide.svg
      : '${neckSide.svg}<g transform="rotate(${-degrees} 188 104)">${hangSide.svg}</g>';

  // --- Meringkuk -------------------------------------------------------------------------------

  String get topCurlSvg => _top == null
      ? ''
      : '<g clip-path="url(#cu)">'
          '<path d="M84 30C100 80 100 130 92 170H186C196 130 190 80 172 30Z" fill="${_top.base}"/>'
          '${ShibaWearArt.curlTop[outfit.top] ?? ''}'
          '<path d="M172 30C190 80 196 130 186 170M84 30C100 80 100 130 92 170" fill="none" stroke="${_top.line}" stroke-width="4"/>'
          '</g>';

  /// Di belakang kepala (syal, bandana) atau di depannya (dasi kupu-kupu).
  String get neckCurlSvg => outfit.neck == 'bowtie' ? '' : ShibaWearArt.curlNeck[outfit.neck] ?? '';
  String get bowCurlSvg => outfit.neck == 'bowtie' ? ShibaWearArt.curlNeck['bowtie']! : '';

  // --- Tampak depan ----------------------------------------------------------------------------

  String get headFrontSvg =>
      '${ShibaWearArt.frontEye[outfit.eye] ?? ''}${ShibaWearArt.frontHead[outfit.head] ?? ''}';

  String get neckFrontSvg =>
      ShibaWearArt.frontNeck[outfit.neck] ??
      '<path d="M62 126C78 142 122 142 138 126" fill="none" stroke="${c.col}" stroke-width="9" stroke-linecap="round"/>'
          '<circle cx="100" cy="146" r="9" fill="${c.coin}" stroke="${c.coin2}" stroke-width="2.2"/>';

  String get feetFrontSvg => ShibaWearArt.frontFeet[outfit.feet] ?? '';

  /// Baju pada pose duduk; [body] = path badan.
  String topFrontSvg(String body) {
    if (_top == null) return '';
    String stroke(double width) =>
        'fill="none" stroke="${_top.line}" stroke-width="$width" stroke-linejoin="round" stroke-linecap="round"';
    return '<defs><clipPath id="cl"><path d="$body"/></clipPath>'
        '<clipPath id="cf"><path d="M40 100H160V174C150 178 142 179 132 179V181C124 184 114 184 106 181V178H94V181C86 184 76 184 68 181V179C58 179 50 178 40 174Z"/></clipPath></defs>'
        '<g clip-path="url(#cf)"><g clip-path="url(#cl)"><path d="M40 100H160V190H40Z" fill="${_top.base}"/>'
        '${ShibaWearArt.frontTop[outfit.top] ?? ''}</g><path d="$body" ${stroke(2)}/></g>'
        '<path d="M69 160V181M95 162V181M105 162V181M131 160V181" ${stroke(1.6)}/>'
        '<path d="M69 180C76 184 88 184 95 180M105 180C112 184 124 184 131 180" ${stroke(3)}/>'
        '<path d="M49 175C56 178 62 179 69 179M95 178H105M131 179C138 179 145 178 151 175" ${stroke(2.6)}/>';
  }
}
