import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

/// Pengacakan PIN dengan PBKDF2-HMAC-SHA256, supaya PIN asli tidak pernah tersimpan.
class PinHash {
  PinHash._();

  static const int iterations = 10000;

  static String newSalt([Random? random]) {
    final r = random ?? Random.secure();
    return base64Encode(List<int>.generate(16, (_) => r.nextInt(256)));
  }

  static String hash(String pin, String salt, {int rounds = iterations}) {
    final hmac = Hmac(sha256, utf8.encode(pin));
    // Satu blok (32 byte) sudah cukup: panjang keluaran = panjang SHA-256.
    var u = hmac.convert([...base64Decode(salt), 0, 0, 0, 1]).bytes;
    final out = Uint8List.fromList(u);
    for (var i = 1; i < rounds; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < out.length; j++) {
        out[j] ^= u[j];
      }
    }
    return base64Encode(out);
  }

  /// Perbandingan dengan waktu tetap.
  static bool matches(String pin, String salt, String expected, {int rounds = iterations}) {
    final a = utf8.encode(hash(pin, salt, rounds: rounds));
    final b = utf8.encode(expected);
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  /// Lama menunggu setelah [fails] kali salah berturut-turut.
  static Duration lockout(int fails) {
    if (fails < 5) return Duration.zero;
    final step = min(fails - 5, 5); // 30 dtk, 1 mnt, 2 mnt, 4 mnt, 8 mnt, 16 mnt
    return Duration(seconds: 30 * (1 << step));
  }
}
