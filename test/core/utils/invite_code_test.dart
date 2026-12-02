// test/core/utils/invite_code_test.dart
//
// InviteCode testleri: kod üretimi ve girilen kodun sadeleştirilmesi.

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/utils/invite_code.dart';

/// Hep aynı sayıyı döndüren sahte üreteç.
class _FixedRandom implements Random {
  _FixedRandom(this.value);

  final int value;

  @override
  int nextInt(int max) => value;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;
}

void main() {
  test('6 rakamlı kod üretir', () {
    final code = InviteCode.generate(Random(42));

    expect(code, hasLength(6));
    expect(RegExp(r'^\d{6}$').hasMatch(code), isTrue);
  });

  test('baştaki sıfırlar korunur', () {
    expect(InviteCode.generate(_FixedRandom(0)), '000000');
  });

  test('normalize boşluk ve tireyi atar, hatalı kodu reddeder', () {
    expect(InviteCode.normalize('123 456'), '123456');
    expect(InviteCode.normalize(' 123-456 '), '123456');
    expect(InviteCode.normalize('12345'), isNull);
    expect(InviteCode.normalize('1234567'), isNull);
    expect(InviteCode.normalize('12a456'), isNull);
  });
}
