import 'package:flutter/painting.dart';

/// Satu bentuk pakaian: garis [d] (perintah path absolut M, L, C, Z) dengan isian dan garis tepi.
/// Data yang sama dipakai untuk potongan SVG dan untuk digambar langsung di kanvas (shiba berjalan).
class WearShape {
  const WearShape(
    this.d, {
    this.fill,
    this.line,
    this.width = 0,
    this.alpha = 1,
    this.butt = false,
  });

  final String d;

  /// Warna `#RRGGBB`; null = tanpa isian atau tanpa garis.
  final String? fill;
  final String? line;
  final double width;

  /// Kepekatan isian (kaca bening).
  final double alpha;

  /// Ujung garis rata; bawaan membulat.
  final bool butt;

  static final Map<String, Path> _paths = {};
  static final RegExp _token = RegExp(r'[MLCZ]|-?\d+(?:\.\d+)?');

  /// Path siap gambar; hasilnya disimpan karena dipakai di setiap bingkai.
  static Path path(String d) => _paths.putIfAbsent(d, () {
        final tokens = _token.allMatches(d).map((m) => m[0]!).toList();
        final path = Path();
        var i = 0;
        double n() => double.parse(tokens[i++]);
        while (i < tokens.length) {
          switch (tokens[i++]) {
            case 'M':
              path.moveTo(n(), n());
            case 'L':
              path.lineTo(n(), n());
            case 'C':
              path.cubicTo(n(), n(), n(), n(), n(), n());
            default:
              path.close();
          }
        }
        return path;
      });

  static Color color(String hex) =>
      Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));

  void paint(Canvas canvas) {
    final shape = path(d);
    if (fill != null) {
      canvas.drawPath(shape, Paint()..color = color(fill!).withValues(alpha: alpha));
    }
    if (line != null) {
      canvas.drawPath(
        shape,
        Paint()
          ..color = color(line!)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = butt ? StrokeCap.butt : StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  String get svg {
    final stroke = line == null
        ? ''
        : ' stroke="$line" stroke-width="$width" stroke-linejoin="round"'
            ' stroke-linecap="${butt ? 'butt' : 'round'}"';
    final opacity = alpha < 1 ? ' fill-opacity="$alpha"' : '';
    return '<path d="$d" fill="${fill ?? 'none'}"$opacity$stroke/>';
  }
}

extension WearShapes on List<WearShape> {
  String get svg => map((shape) => shape.svg).join();

  void paint(Canvas canvas) {
    for (final shape in this) {
      shape.paint(canvas);
    }
  }
}
