import 'package:flutter/widgets.dart' show BuildContext, MediaQuery;
import 'package:flutter/animation.dart';

/// Durasi & kurva animasi yang seragam di seluruh aplikasi (mengacu pada
/// token motion Material 3: singkat, masuk melambat di akhir).
class AppMotion {
  static const Duration fast = Duration(milliseconds: 200);
  static const Duration medium = Duration(milliseconds: 350);
  static const Duration countUp = Duration(milliseconds: 700);

  /// Untuk elemen yang masuk ke layar (cepat di awal, melambat di akhir).
  static const Curve enter = Cubic(0.05, 0.7, 0.1, 1.0);

  /// Untuk perubahan yang tetap berada di layar.
  static const Curve standard = Cubic(0.2, 0.0, 0.0, 1.0);

  /// Lewati animasi bila pengguna mematikannya di pengaturan perangkat.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;
}
