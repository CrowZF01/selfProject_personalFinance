import 'package:flutter/foundation.dart';
import 'native_bridge.dart';

/// Permintaan dari luar aplikasi (widget layar utama, notifikasi) yang menunggu dijalankan
/// oleh `MainScreen` setelah kunci dibuka dan perkenalan selesai.
class AppActions {
  AppActions._();

  static const String add = 'add';

  static final ValueNotifier<String?> pending = ValueNotifier<String?>(null);

  static Future<void> init() async {
    NativeBridge.onAction((a) => pending.value = a);
    final launch = await NativeBridge.takeLaunchAction();
    if (launch != null) pending.value = launch;
  }

  /// Mengambil sekaligus mengosongkan permintaan yang menunggu.
  static String? take() {
    final v = pending.value;
    pending.value = null;
    return v;
  }
}
