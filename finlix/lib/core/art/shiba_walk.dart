import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'shiba_art.dart';

/// Shiba berjalan tampak samping (menghadap kanan), digambar per bingkai di kotak 270x200.
///
/// Telapak bergerak lurus ke belakang selama menapak, lalu terangkat dan maju. Lutut, tumit, dan siku
/// dihitung dari posisi telapak (kinematika terbalik). Supaya telapak tidak terlihat meluncur, gambar
/// harus digeser dengan kecepatan [unitsPerSecond] x (lebar gambar / [boxWidth]).
class ShibaWalkPainter extends CustomPainter {
  const ShibaWalkPainter({
    required this.phase,
    required this.dark,
    this.accessory = 'none',
    this.coin = false,
  });

  /// Fase langkah 0..1 (berulang).
  final double phase;
  final bool dark;

  /// Aksesori di kepala (id yang sama dengan `ShibaArt.accessorySvg`).
  final String accessory;

  /// Menggigit koin (setelah transaksi tersimpan).
  final bool coin;

  static const double boxWidth = 270;
  static const double boxHeight = 200;
  static const double aspect = boxHeight / boxWidth;

  /// Lama satu siklus langkah (detik).
  static const double cycleSeconds = 0.72;

  static const double _ground = 184;
  static const double _stride = 38;
  static const double _duty = 0.56; // bagian siklus saat telapak menapak
  static const double unitsPerSecond = _stride / (_duty * cycleSeconds);

  // Derap diagonal; kaki belakang sedikit lebih dulu dari kaki depan pasangannya.
  static const double _farHind = 0.5, _farFore = 0.06, _nearHind = 0, _nearFore = 0.56;

  static final Path _body = _parse(
    'M58 118C55 98 66 86 88 86C112 87 130 88 142 78C152 68 156 56 164 44L206 80'
    'C198 98 194 112 184 128C176 141 156 145 134 140C114 136 100 141 86 143C68 145 60 134 58 118Z',
  );
  static final Path _bodyCream = _parse(
    'M212 74C190 82 178 92 170 108C160 126 128 128 92 137L80 152L220 152Z',
  );
  static final Path _head = _parse(
    'M158 66C155 42 170 27 191 27C208 27 219 36 223 49C225 53 230 54 235 57C242 60 243 68 239 74'
    'C234 81 226 85 216 87C208 96 194 100 182 97C166 94 160 82 158 66Z',
  );
  static final Path _headCream = _parse(
    'M248 65C236 69 228 65 221 64C210 63 204 72 196 74C182 76 172 76 164 84L170 108L250 108Z',
  );
  static final Path _farEar = _parse('M190 34C192 18 198 8 205 5C212 12 216 24 215 40Z');
  static final Path _nearEar = _parse(
    'M166 44C162 24 167 9 175 4C187 10 198 22 200 35C190 32 176 35 166 44Z',
  );
  static final Path _nearEarLine = _parse('M166 45C162 24 167 9 175 4C187 10 198 22 200 36');
  static final Path _innerEar = _parse(
    'M173 34C171 24 173 16 177 12C184 17 190 23 192 30C185 29 179 30 173 34Z',
  );
  static final Path _nose = _parse(
    'M233 56C239 55.5 243.5 58.5 242.5 62.5C241 66.5 235 66 233 62.5C232 60 231.5 57 233 56Z',
  );
  static final Path _mouth = _parse('M237 66C237 72 230 75.5 221 72.5');
  static final Path _tail = _parse(
    'M82 98C60 101 43 88 43 69C43 51 58 42 72 46C85 50 88 62 80 70',
  );
  static final Path _tailCream = _parse('M53 76C49 64 58 53 69 55C77 57 79 64 74 68');
  static final Path _collar = _parse('M157 84C166 97 180 103 195 101');

  @override
  void paint(Canvas canvas, Size size) {
    final c = ShibaCoat.of(dark: dark);
    final coat = _hex(c.coat);
    final cream = _hex(c.cream);
    final line = _hex(c.line);
    final t = phase % 1.0;

    canvas.save();
    canvas.scale(size.width / boxWidth);

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(126, 186), width: 148, height: 11),
      Paint()..color = dark ? const Color(0x59000000) : const Color(0x298C5532),
    );

    final far = _LegColors(_hex(c.shade), _hex(c.cline), line);
    _drawLeg(canvas, t + _farHind, far, hind: true);
    _drawLeg(canvas, t + _farFore, far, hind: false);

    final bob = _bob(t);
    canvas.save();
    canvas.translate(0, -bob);
    _rotated(canvas, const Offset(80, 96), 8 * math.sin(4 * math.pi * t), () {
      canvas.drawPath(_tail, _stroke(line, 24));
      canvas.drawPath(_tail, _stroke(coat, 21));
      canvas.drawPath(_tailCream, _stroke(cream, 8));
    });
    canvas.drawPath(_body, Paint()..color = coat);
    _clipped(canvas, _body, () => canvas.drawPath(_bodyCream, Paint()..color = cream));
    canvas.drawPath(_body, _stroke(line, 1.6));
    canvas.restore();

    final near = _LegColors(coat, cream, line);
    _drawLeg(canvas, t + _nearHind, near, hind: true);
    _drawLeg(canvas, t + _nearFore, near, hind: false);

    canvas.save();
    canvas.translate(0, -bob);
    canvas.drawPath(_collar, _stroke(_hex(c.col), 8));
    canvas.drawCircle(const Offset(190, 110), 7, Paint()..color = _hex(c.coin));
    canvas.drawCircle(const Offset(190, 110), 7, _stroke(_hex(c.coin2), 1.8));
    _rotated(
      canvas,
      const Offset(170, 90),
      1.8 * math.sin(4 * math.pi * t + 1),
      () => _drawHead(canvas, c),
    );
    canvas.restore();
    canvas.restore();
  }

  void _drawHead(Canvas canvas, ShibaCoat c) {
    final coat = Paint()..color = _hex(c.coat);
    final line = _stroke(_hex(c.line), 1.6);
    final ink = Paint()..color = _hex(c.ink);

    canvas.drawPath(_farEar, Paint()..color = _hex(c.shade));
    canvas.drawPath(_farEar, line);
    canvas.drawPath(_head, coat);
    _clipped(canvas, _head, () => canvas.drawPath(_headCream, Paint()..color = _hex(c.cream)));
    canvas.drawPath(_head, line);
    canvas.drawPath(_nearEar, coat);
    canvas.drawPath(_nearEarLine, line);
    canvas.drawPath(_innerEar, Paint()..color = _hex(c.ear));

    _rotated(canvas, const Offset(211, 43), 18, () {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(211, 43), width: 9.2, height: 5.8),
        Paint()..color = _hex(c.brow),
      );
    });
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(212, 57), width: 9.2, height: 11.2),
      ink,
    );
    canvas.drawCircle(const Offset(213.8, 54.8), 1.9, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(200, 72), width: 14, height: 8.4),
      Paint()..color = _hex(c.blush).withValues(alpha: 0.6),
    );
    canvas.drawPath(_nose, ink);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(237, 58.5), width: 4, height: 2),
      Paint()..color = const Color(0x8CFFFFFF),
    );
    canvas.drawPath(_mouth, _stroke(_hex(c.ink), 2.2));
    _drawAccessory(canvas);
    if (coin) {
      const center = Offset(246, 70);
      canvas.drawCircle(center, 11, Paint()..color = _hex(c.coin));
      canvas.drawCircle(center, 11, _stroke(_hex(c.coin2), 2.4));
      canvas.drawCircle(center, 6, _stroke(_hex(c.coin2).withValues(alpha: 0.7), 1.8));
    }
  }

  // --- Aksesori tampak samping -----------------------------------------------------------------

  static final Path _bowWing = _parse('M0 0C-14 -16 -24 -12 -23 0C-24 12 -14 16 0 0Z');
  static final Path _beret = _parse('M-17 4C-26 -10 -8 -19 8 -16C23 -13 26 -2 17 5C6 1 -6 1 -17 4Z');
  static final Path _partyHat = _parse('M0 -30L13 1C5 4 -5 4 -13 1Z');
  static final Path _crown = _parse('M-17 2L-19 -17L-9 -9L0 -21L9 -9L19 -17L17 2C8 5 -8 5 -17 2Z');
  static final Path _bandRed = _parse('M165 49C180 38 205 32 218 40');
  static final Path _bandWhite = _parse('M165 52C180 41 205 35 218 43');
  static final Path _bandKnot =
      _parse('M165 50C158 50 152 54 149 61L156 61L155 68C161 65 166 60 168 53Z');

  void _drawAccessory(Canvas canvas) {
    // Menggambar di titik ([x], [y]) dengan kemiringan dan skala tertentu.
    void at(double x, double y, double degrees, double scale, void Function() draw) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(degrees * math.pi / 180);
      canvas.scale(scale);
      draw();
      canvas.restore();
    }

    void shape(Path path, int fill, int line, double width) {
      canvas.drawPath(path, Paint()..color = Color(fill));
      canvas.drawPath(path, _stroke(Color(line), width));
    }

    void dot(Offset center, double r, int fill, [int? line, double width = 2]) {
      canvas.drawCircle(center, r, Paint()..color = Color(fill));
      if (line != null) canvas.drawCircle(center, r, _stroke(Color(line), width));
    }

    switch (accessory) {
      case 'bow':
        at(203, 31, 14, 0.62, () {
          shape(_bowWing, 0xFFF2708A, 0xFFB8465F, 2.6);
          canvas.save();
          canvas.scale(-1, 1);
          shape(_bowWing, 0xFFF2708A, 0xFFB8465F, 2.6);
          canvas.restore();
          dot(Offset.zero, 6.5, 0xFFFF9DB0, 0xFFB8465F, 2.6);
        });
      case 'glasses':
        final frame = _stroke(const Color(0xFF5B3A2E), 2.8);
        final far = Rect.fromCenter(center: const Offset(227, 56), width: 9, height: 16);
        canvas.drawLine(const Offset(203, 55), const Offset(178, 51), frame);
        canvas.drawOval(far, Paint()..color = const Color(0x40FFFFFF));
        canvas.drawOval(far, frame);
        dot(const Offset(212.5, 57), 9.5, 0x38FFFFFF);
        canvas.drawCircle(const Offset(212.5, 57), 9.5, frame);
      case 'flower':
        at(182, 41, 0, 0.62, () {
          for (var i = 0; i < 5; i++) {
            dot(Offset.fromDirection(-math.pi / 2 + i * 2 * math.pi / 5, 11), 8, 0xFFFFF3DF,
                0xFFD9824A);
          }
          dot(Offset.zero, 6.5, 0xFFFFD166, 0xFFD9824A);
        });
      case 'beret':
        at(204, 33, 14, 1, () {
          canvas.drawLine(
            const Offset(4, -17),
            const Offset(8, -21),
            _stroke(const Color(0xFF8F3440), 2.6),
          );
          shape(_beret, 0xFFC9545F, 0xFF8F3440, 1.8);
        });
      case 'party':
        at(205, 34, 16, 1, () {
          shape(_partyHat, 0xFF8FC7E8, 0xFF4C86AA, 1.8);
          final stripe = _stroke(const Color(0xFFFFF3DF), 3);
          canvas.drawLine(const Offset(-5, -18), const Offset(6.5, -13), stripe);
          canvas.drawLine(const Offset(-9, -8), const Offset(10, -4), stripe);
          dot(const Offset(0, -30), 4, 0xFFFFD166, 0xFFD19A2E, 1.6);
        });
      case 'crown':
        at(205, 34, 15, 1, () {
          shape(_crown, 0xFFFFD166, 0xFFC98F22, 1.8);
          dot(const Offset(0, -3), 2.6, 0xFFF2708A);
        });
      case 'band':
        final white = _stroke(const Color(0xFFFFFFFF), 7)..strokeCap = StrokeCap.butt;
        final red = _stroke(const Color(0xFFD83A46), 4.5)..strokeCap = StrokeCap.butt;
        canvas.drawPath(_bandWhite, white);
        canvas.drawPath(_bandRed, red);
        shape(_bandKnot, 0xFFD83A46, 0xFFA92430, 1.4);
    }
  }

  // --- Kaki ------------------------------------------------------------------------------------

  /// Naik-turun badan: dua kali per siklus.
  static double _bob(double t) => 1.1 * (1 - math.cos(4 * math.pi * (t + 0.1)));

  void _drawLeg(Canvas canvas, double phase, _LegColors colors, {required bool hind}) {
    // Badan pada saat ini naik setinggi bob; pangkal kaki ikut naik.
    final bob = _bob(this.phase % 1.0);
    final foot = _Foot.at(phase % 1.0, hind ? 80 : 155, hind ? 11 : 12, hind: hind);
    final ankle = Offset(
      foot.x - 1 + 7 * math.sin(foot.angle),
      foot.y - 7 * math.cos(foot.angle),
    );

    final List<_Joint> joints;
    if (hind) {
      final hip = Offset(84, 118 - bob);
      final lean = foot.swinging
          ? 0.42 + 0.38 * math.sin(math.pi * foot.progress)
          : 0.06 + 0.36 * foot.progress;
      final hock = ankle - Offset(17 * math.sin(lean), 17 * math.cos(lean));
      final knee = _bend(hip, hock, 24, 24, -1);
      final mid = Offset.lerp(hip, knee, 0.5)!;
      joints = [
        _Joint(hip.dx, hip.dy - 10, 36),
        _Joint(mid.dx, mid.dy, 32),
        _Joint(knee.dx - 3, knee.dy + 1, 22),
        _Joint(hock.dx, hock.dy, 14.5),
        _Joint(ankle.dx, ankle.dy, 13),
      ];
    } else {
      final shoulder = Offset(150, 118 - bob);
      final wrist = ankle -
          Offset(foot.swinging ? 3 * math.sin(math.pi * foot.progress) : 0, 13);
      final elbow = _bend(shoulder, wrist, 24, 25, 1);
      final mid = Offset.lerp(shoulder, elbow, 0.55)!;
      joints = [
        _Joint(shoulder.dx - 4, shoulder.dy - 14, 16),
        _Joint(shoulder.dx, shoulder.dy, 27),
        _Joint(mid.dx, mid.dy, 24),
        _Joint(elbow.dx, elbow.dy, 18.5),
        _Joint(wrist.dx, wrist.dy, 14.5),
        _Joint(ankle.dx, ankle.dy, 13),
      ];
    }

    final spine = _spline(joints, 4);
    final (left, right) = _sides(spine);
    final sock = (spine.length * 0.62).round();

    canvas.drawPath(_ribbon(left, right), Paint()..color = colors.coat);
    canvas.drawPath(
      _ribbon(left.sublist(sock), right.sublist(sock)),
      Paint()..color = colors.sock,
    );

    // Garis tepi hanya dari bawah badan ke pergelangan, supaya paha tampak menyatu dengan badan.
    final edgeY = (hind ? 132 : 137) - bob;
    final next = spine.indexWhere((j) => j.y > edgeY);
    if (next > 0) {
      final f = (edgeY - spine[next - 1].y) / (spine[next].y - spine[next - 1].y);
      final edges = Path();
      for (final side in [left, right]) {
        _smooth(edges, [Offset.lerp(side[next - 1], side[next], f)!, ...side.sublist(next)]);
      }
      canvas.drawPath(edges, _stroke(colors.line, 1.6));
    }

    final paw = _paw(foot);
    canvas.drawPath(paw, Paint()..color = colors.sock);
    canvas.drawPath(paw, _stroke(colors.line, 1.6));
  }

  static const List<Offset> _pawShape = [
    Offset(-7, -6), Offset(-7.5, -1), Offset(-5, 0), Offset(4, 0), Offset(11, 0),
    Offset(13, -3.5), Offset(9.5, -8), Offset(4, -10), Offset(-3, -10), Offset(-7, -6),
  ];

  static Path _paw(_Foot foot) {
    final s = math.sin(foot.angle), c = math.cos(foot.angle);
    final path = Path();
    _smooth(path, [
      for (final p in _pawShape)
        Offset(foot.x - 1 + p.dx * c - p.dy * s, foot.y + p.dx * s + p.dy * c),
    ]);
    return path..close();
  }

  /// Sendi tengah dari dua ruas sepanjang [l1] dan [l2] antara [a] dan [b]; [side] arah tekuknya.
  static Offset _bend(Offset a, Offset b, double l1, double l2, int side) {
    final d = b - a;
    final dist = d.distance.clamp((l1 - l2).abs() + 0.1, (l1 + l2) * 0.999);
    final cosA = (l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist);
    final angle = d.direction + side * math.acos(cosA.clamp(-1.0, 1.0));
    return a + Offset.fromDirection(angle, l1);
  }

  /// Kurva Catmull-Rom melalui [joints], [steps] titik per ruas (lebar ikut dihaluskan).
  static List<_Joint> _spline(List<_Joint> joints, int steps) {
    final q = [joints.first, ...joints, joints.last];
    final out = <_Joint>[];
    for (var i = 1; i < q.length - 2; i++) {
      for (var k = 0; k < steps; k++) {
        final t = k / steps;
        double mix(double Function(_Joint) v) {
          final a = v(q[i - 1]), b = v(q[i]), c = v(q[i + 1]), d = v(q[i + 2]);
          return 0.5 *
              (2 * b +
                  (c - a) * t +
                  (2 * a - 5 * b + 4 * c - d) * t * t +
                  (3 * b - a - 3 * c + d) * t * t * t);
        }

        out.add(_Joint(mix((j) => j.x), mix((j) => j.y), mix((j) => j.width)));
      }
    }
    return out..add(joints.last);
  }

  /// Titik tepi kiri dan kanan dari garis tengah yang lebarnya berubah-ubah.
  static (List<Offset>, List<Offset>) _sides(List<_Joint> s) {
    final left = <Offset>[], right = <Offset>[];
    for (var i = 0; i < s.length; i++) {
      final a = s[math.max(i - 1, 0)], b = s[math.min(i + 1, s.length - 1)];
      final d = Offset(b.x - a.x, b.y - a.y);
      final len = d.distance == 0 ? 1.0 : d.distance;
      final n = Offset(-d.dy, d.dx) * (s[i].width / 2 / len);
      left.add(Offset(s[i].x, s[i].y) + n);
      right.add(Offset(s[i].x, s[i].y) - n);
    }
    return (left, right);
  }

  static Path _ribbon(List<Offset> left, List<Offset> right) {
    final path = Path();
    _smooth(path, [...left, ...right.reversed]);
    return path..close();
  }

  /// Menambahkan kurva halus melalui [p] ke [path].
  static void _smooth(Path path, List<Offset> p) {
    path.moveTo(p.first.dx, p.first.dy);
    for (var i = 0; i < p.length - 1; i++) {
      final a = p[math.max(i - 1, 0)], b = p[i], c = p[i + 1];
      final d = p[math.min(i + 2, p.length - 1)];
      final c1 = b + (c - a) / 6, c2 = c - (d - b) / 6;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, c.dx, c.dy);
    }
  }

  // --- Alat bantu ------------------------------------------------------------------------------

  static Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  static void _rotated(Canvas canvas, Offset pivot, double degrees, void Function() draw) {
    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(degrees * math.pi / 180);
    canvas.translate(-pivot.dx, -pivot.dy);
    draw();
    canvas.restore();
  }

  static void _clipped(Canvas canvas, Path clip, void Function() draw) {
    canvas.save();
    canvas.clipPath(clip);
    draw();
    canvas.restore();
  }

  static Color _hex(String hex) =>
      Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));

  static final RegExp _token = RegExp(r'[MLCZ]|-?\d+(?:\.\d+)?');

  /// Path SVG sederhana: hanya perintah absolut M, L, C, Z.
  static Path _parse(String d) {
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
  }

  @override
  bool shouldRepaint(covariant ShibaWalkPainter old) =>
      old.phase != phase ||
      old.dark != dark ||
      old.accessory != accessory ||
      old.coin != coin;
}

class _LegColors {
  const _LegColors(this.coat, this.sock, this.line);

  final Color coat;
  final Color sock;
  final Color line;
}

class _Joint {
  const _Joint(this.x, this.y, this.width);

  final double x;
  final double y;
  final double width;
}

/// Posisi dan kemiringan telapak pada satu saat.
class _Foot {
  const _Foot(this.x, this.y, this.angle, this.progress, {required this.swinging});

  final double x;
  final double y;
  final double angle;

  /// 0..1 di dalam tahap menapak atau mengayun.
  final double progress;
  final bool swinging;

  static _Foot at(double p, double centerX, double lift, {required bool hind}) {
    const stride = ShibaWalkPainter._stride;
    const duty = ShibaWalkPainter._duty;
    if (p < duty) {
      final q = p / duty;
      final start = hind ? 0.7 : 0.75;
      final roll = math.max(0.0, (q - start) / (1 - start));
      return _Foot(
        centerX + stride / 2 - stride * q,
        ShibaWalkPainter._ground,
        roll * roll * 0.25,
        q,
        swinging: false,
      );
    }
    final q = (p - duty) / (1 - duty);
    final ease = q * q * (3 - 2 * q);
    final arc = math.max(0.0, math.sin(math.pi * q));
    return _Foot(
      centerX - stride / 2 + stride * ease,
      ShibaWalkPainter._ground - lift * math.pow(arc, 1.2),
      0.5 * arc,
      q,
      swinging: true,
    );
  }
}
