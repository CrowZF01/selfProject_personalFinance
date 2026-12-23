import 'package:flutter/foundation.dart';

/// Kejadian yang ditanggapi shiba di beberapa tempat sekaligus.
class ShibaMoments {
  ShibaMoments._();

  /// Naik satu setiap transaksi baru tersimpan: shiba makan di Home dan lari membawa koin.
  static final ValueNotifier<int> saved = ValueNotifier<int>(0);
}
