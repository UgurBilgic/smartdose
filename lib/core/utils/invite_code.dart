// lib/core/utils/invite_code.dart
//
// Bakıcı davet kodunu üreten ve kullanıcının girdiği kodu sadeleştiren
// yardımcı.
//
// Kod 6 rakamdan oluşur (sesle söylemesi ve elle girmesi kolay). Üretimde
// dışarıdan verilen Random kullanılır; uygulamada Random.secure, testlerde
// tohumlu Random takılır.

import 'dart:math';

/// Davet kodu üretme ve doğrulama işlemleri.
abstract final class InviteCode {
  /// Kodun hane sayısı.
  static const int length = 6;

  /// Davet kodunun geçerlilik süresi.
  static const Duration validity = Duration(hours: 24);

  static final RegExp _digitsOnly = RegExp(r'^\d+$');

  /// [random] ile 6 haneli bir kod üretir (baştaki sıfırlar korunur).
  static String generate(Random random) {
    final buffer = StringBuffer();
    for (var i = 0; i < length; i++) {
      buffer.write(random.nextInt(10));
    }
    return buffer.toString();
  }

  /// Kullanıcının girdiği metindeki boşluk ve tireleri atar; sonuç 6 rakam
  /// değilse null döner.
  static String? normalize(String input) {
    final code = input.replaceAll(RegExp(r'[\s-]'), '');
    if (code.length != length || !_digitsOnly.hasMatch(code)) return null;
    return code;
  }
}
