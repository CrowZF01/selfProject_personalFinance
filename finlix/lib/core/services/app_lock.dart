import 'package:flutter/foundation.dart';
import '../database/db_helper.dart';
import '../logic/pin_hash.dart';
import 'native_bridge.dart';

/// Kunci aplikasi: PIN 6 digit (tersimpan teracak) dan opsional sidik jari.
///
/// Yang dikunci adalah tampilan aplikasi. File databasenya sendiri tidak dienkripsi; Android
/// melindunginya di penyimpanan pribadi aplikasi.
class AppLock extends ChangeNotifier {
  AppLock._();
  static final AppLock instance = AppLock._();

  static const int pinLength = 6;

  /// Lama aplikasi boleh ditinggal sebelum terkunci lagi.
  static const Duration grace = Duration(seconds: 30);

  String? _hash;
  String? _salt;
  bool _biometric = false;
  bool _locked = false;
  int _fails = 0;
  DateTime? _until;

  bool get enabled => _hash != null && _salt != null;
  bool get biometricEnabled => enabled && _biometric;
  bool get locked => _locked;

  /// Sisa waktu tunggu setelah terlalu sering salah PIN.
  Duration get waitTime {
    final until = _until;
    if (until == null) return Duration.zero;
    final left = until.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  Future<void> init() async {
    final db = DbHelper.instance;
    _hash = await db.getSetting('lock_pin_hash');
    _salt = await db.getSetting('lock_pin_salt');
    _biometric = await db.getSetting('lock_biometric') == 'true';
    _fails = int.tryParse(await db.getSetting('lock_fails') ?? '') ?? 0;
    _until = DateTime.tryParse(await db.getSetting('lock_until') ?? '');
    _locked = enabled;
    await NativeBridge.setPrivate(enabled);
    // Versi lama menyimpan PIN apa adanya dan tidak pernah memakainya untuk mengunci.
    await db.deleteSetting('user_pin');
    await db.deleteSetting('biometric_enabled');
  }

  void lock() {
    if (!enabled || _locked) return;
    _locked = true;
    notifyListeners();
  }

  /// Memeriksa PIN tanpa membuka kunci. Mencatat kegagalan dan waktu tunggu.
  Future<bool> check(String pin) async {
    if (!enabled || waitTime > Duration.zero) return false;
    final ok = PinHash.matches(pin, _salt!, _hash!);
    final db = DbHelper.instance;
    if (ok) {
      if (_fails > 0) {
        _fails = 0;
        _until = null;
        await db.deleteSetting('lock_fails');
        await db.deleteSetting('lock_until');
      }
      return true;
    }
    _fails++;
    final wait = PinHash.lockout(_fails);
    _until = wait == Duration.zero ? null : DateTime.now().add(wait);
    await db.setSetting('lock_fails', '$_fails');
    if (_until != null) await db.setSetting('lock_until', _until!.toIso8601String());
    return false;
  }

  Future<bool> unlock(String pin) async {
    if (!await check(pin)) return false;
    _release();
    return true;
  }

  Future<bool> unlockWithBiometric({
    required String title,
    required String subtitle,
    required String cancel,
  }) async {
    if (!biometricEnabled) return false;
    final ok = await NativeBridge.authenticate(
      title: title,
      subtitle: subtitle,
      cancel: cancel,
    );
    if (ok) _release();
    return ok;
  }

  void _release() {
    _locked = false;
    notifyListeners();
  }

  /// Memasang atau mengganti PIN. Melempar [StateError] bila gagal tersimpan.
  Future<void> setPin(String pin) async {
    final salt = PinHash.newSalt();
    final hash = PinHash.hash(pin, salt);
    final db = DbHelper.instance;
    await db.setSetting('lock_pin_salt', salt);
    await db.setSetting('lock_pin_hash', hash);
    if (await db.getSetting('lock_pin_hash') != hash ||
        await db.getSetting('lock_pin_salt') != salt) {
      throw StateError('PIN gagal disimpan');
    }
    _salt = salt;
    _hash = hash;
    _fails = 0;
    _until = null;
    await NativeBridge.setPrivate(true);
    notifyListeners();
  }

  Future<void> setBiometric(bool value) async {
    _biometric = value;
    await DbHelper.instance.setSetting('lock_biometric', '$value');
    notifyListeners();
  }

  Future<void> disable() async {
    final db = DbHelper.instance;
    for (final k in const [
      'lock_pin_hash',
      'lock_pin_salt',
      'lock_biometric',
      'lock_fails',
      'lock_until',
    ]) {
      await db.deleteSetting(k);
    }
    _hash = null;
    _salt = null;
    _biometric = false;
    _fails = 0;
    _until = null;
    _locked = false;
    await NativeBridge.setPrivate(false);
    notifyListeners();
  }
}
