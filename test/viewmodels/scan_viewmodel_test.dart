// test/viewmodels/scan_viewmodel_test.dart
//
// ScanViewModel testleri: geçerli ve geçersiz kodlar, tekrar eden okumaların
// yok sayılması, kamera hatası ve sıfırlama.

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/utils/gs1_parser.dart';
import 'package:smartdose/viewmodels/scan_viewmodel.dart';

void main() {
  const gtin = '08690000000012';
  const validCode = '01${gtin}17270331';
  const otherValidCode = '01${gtin}10AB123';
  const invalidCode = 'bu-bir-karekod-degil';

  late ScanViewModel viewModel;
  late int notifications;

  setUp(() {
    viewModel = ScanViewModel();
    notifications = 0;
    viewModel.addListener(() => notifications++);
  });

  tearDown(() => viewModel.dispose());

  test('başlangıçta tarıyor ve sonuç yok', () {
    expect(viewModel.status, ScanStatus.scanning);
    expect(viewModel.result, isNull);
  });

  test('geçerli kod okunursa scanned olur ve sonuç dolar', () {
    viewModel.onCodeDetected(validCode);

    expect(viewModel.status, ScanStatus.scanned);
    expect(viewModel.result, Gs1Parser.parse(validCode));
    expect(notifications, 1);
  });

  test('okuma tamamlandıktan sonra gelen kodlar yok sayılır', () {
    viewModel.onCodeDetected(validCode);
    viewModel.onCodeDetected(otherValidCode);

    expect(viewModel.result, Gs1Parser.parse(validCode));
    expect(notifications, 1);
  });

  test('geçersiz kod invalid olur', () {
    viewModel.onCodeDetected(invalidCode);

    expect(viewModel.status, ScanStatus.invalid);
    expect(viewModel.result, isNull);
    expect(notifications, 1);
  });

  test('aynı geçersiz kod art arda bildirilirse bir kez işlenir', () {
    viewModel.onCodeDetected(invalidCode);
    viewModel.onCodeDetected(invalidCode);
    viewModel.onCodeDetected(invalidCode);

    expect(notifications, 1);
  });

  test('farklı bir geçersiz kod yeniden işlenir', () {
    viewModel.onCodeDetected(invalidCode);
    viewModel.onCodeDetected('baska-gecersiz-kod');

    expect(notifications, 2);
  });

  test('geçersiz koddan sonra geçerli kod okunabilir', () {
    viewModel.onCodeDetected(invalidCode);
    viewModel.onCodeDetected(validCode);

    expect(viewModel.status, ScanStatus.scanned);
    expect(viewModel.result, Gs1Parser.parse(validCode));
  });

  test('kamera hatası cameraUnavailable yapar ve okumaları yok sayar', () {
    viewModel.onCameraError();
    viewModel.onCodeDetected(validCode);

    expect(viewModel.status, ScanStatus.cameraUnavailable);
    expect(viewModel.result, isNull);
    expect(notifications, 1);
  });

  test('reset sonucu temizler ve yeni taramaya izin verir', () {
    viewModel.onCodeDetected(validCode);
    viewModel.reset();

    expect(viewModel.status, ScanStatus.scanning);
    expect(viewModel.result, isNull);

    viewModel.onCodeDetected(otherValidCode);
    expect(viewModel.status, ScanStatus.scanned);
    expect(viewModel.result, Gs1Parser.parse(otherValidCode));
  });

  test('reset reddedilen kodu unutur; aynı kod yeniden işlenir', () {
    viewModel.onCodeDetected(invalidCode);
    viewModel.reset();
    viewModel.onCodeDetected(invalidCode);

    expect(viewModel.status, ScanStatus.invalid);
    expect(notifications, 3);
  });
}