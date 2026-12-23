import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Jembatan ke kode Android (`MainActivity.kt`): sidik jari, widget layar utama, dan aksi peluncuran.
/// Di platform lain semua pemanggilan diam-diam tidak melakukan apa-apa.
class NativeBridge {
  NativeBridge._();

  static const MethodChannel _channel = MethodChannel('finlix/native');

  static bool get isAndroid => !kIsWeb && Platform.isAndroid;

  static Future<T?> _call<T>(String method, [Object? args]) async {
    if (!isAndroid) return null;
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on PlatformException catch (e) {
      debugPrint('NativeBridge.$method: $e');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// HP punya sensor sidik jari/wajah yang kuat dan sudah didaftarkan pemiliknya.
  static Future<bool> biometricAvailable() async =>
      await _call<bool>('biometricAvailable') ?? false;

  static Future<bool> authenticate({
    required String title,
    required String subtitle,
    required String cancel,
  }) async =>
      await _call<bool>('authenticate', {
        'title': title,
        'subtitle': subtitle,
        'cancel': cancel,
      }) ??
      false;

  /// Menyembunyikan isi aplikasi dari daftar aplikasi terakhir (Android 13+).
  static Future<void> setPrivate(bool value) => _call<void>('setPrivate', value);

  static Future<void> updateWidget(Map<String, Object?> data) =>
      _call<void>('updateWidget', data);

  /// Aksi yang membuka aplikasi (mis. 'add' dari tombol plus di widget); null bila dibuka biasa.
  static Future<String?> takeLaunchAction() => _call<String>('takeLaunchAction');

  /// Dipanggil saat aplikasi sudah terbuka lalu tombol widget diketuk.
  static void onAction(void Function(String action) handler) {
    if (!isAndroid) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'action' && call.arguments is String) {
        handler(call.arguments as String);
      }
    });
  }
}
