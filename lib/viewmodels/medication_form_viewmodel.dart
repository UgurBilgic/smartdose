// lib/viewmodels/medication_form_viewmodel.dart
//
// İlaç onay/ekleme formunun kaydetme mantığını yöneten ViewModel.
//
// Karekoddan gelen bilgi ([scanData]) varsa GTIN, seri no ve parti no oradan
// alınır ve ilaç "scan" olarak, yoksa "manual" olarak kaydedilir. Ad, etken
// madde ve son kullanma tarihi kullanıcının formundan gelir; alan doğrulaması
// form katmanının işidir. Son kullanma tarihi gün olarak saklanır (saat
// bilgisi atılır). Başarılı kayıttan sonra ya da kayıt sürerken gelen ikinci
// çağrı yok sayılır, böylece aynı ilaç iki kez yazılmaz.
//
// Karekod ilaç adını taşımaz. [catalog] verilmişse [lookUpScannedDrug],
// GTIN'i uygulamayla gelen TİTCK kataloğunda arar; bulunan ad ve etken
// madde ([catalogInfo]) ekranda formu önceden doldurur.

import 'package:flutter/foundation.dart';

import '../core/utils/gs1_parser.dart';
import '../models/drug_info.dart';
import '../models/enums/medication_source.dart';
import '../models/medication.dart';
import '../repositories/drug_catalog_repository.dart';
import '../repositories/medication_repository.dart';

/// Kaydetme işleminin durumu.
enum MedicationSaveStatus {
  /// Henüz kaydedilmedi.
  idle,

  /// Kayıt sürüyor.
  saving,

  /// İlaç kaydedildi.
  saved,

  /// Kayıt başarısız oldu; yeniden denenebilir.
  failed,
}

/// Yeni bir ilaç kutusunu kaydeden ViewModel.
class MedicationFormViewModel extends ChangeNotifier {
  /// [now] kaydın oluşturulma anını üretir; verilmezse sistem saati kullanılır.
  /// [catalog] verilmezse karekoddan ad aranmaz.
  MedicationFormViewModel({
    required this._repository,
    required this._uid,
    this.scanData,
    DrugCatalogRepository? catalog,
    DateTime Function()? now,
  })  : _catalog = catalog,
        _now = now ?? DateTime.now;

  final MedicationRepository _repository;
  final String _uid;
  final DrugCatalogRepository? _catalog;
  final DateTime Function() _now;

  DrugInfo? _catalogInfo;
  bool _catalogChecked = false;

  /// Karekoddan okunan bilgi; ilaç elle ekleniyorsa null.
  final Gs1Data? scanData;

  MedicationSaveStatus _status = MedicationSaveStatus.idle;
  bool _disposed = false;

  /// Kaydetme durumu.
  MedicationSaveStatus get status => _status;

  /// İlaç karekoddan mı ekleniyor.
  bool get isScanned => scanData != null;

  /// Katalogda bulunan ilaç bilgisi; aranmadıysa ya da bulunamadıysa null.
  DrugInfo? get catalogInfo => _catalogInfo;

  /// Katalog araması yapıldı mı (sonuç bulunmasa da).
  bool get catalogChecked => _catalogChecked;

  /// Karekoddaki GTIN'i katalogda arar. Karekod ya da katalog yoksa bir şey
  /// yapmaz; arama hatası "bulunamadı" sayılır (form elle doldurulabilir).
  Future<void> lookUpScannedDrug() async {
    final scan = scanData;
    final catalog = _catalog;
    if (scan == null || catalog == null || _disposed) return;

    try {
      _catalogInfo = await catalog.findByGtin(scan.gtin);
    } catch (_) {
      _catalogInfo = null;
    }
    _catalogChecked = true;
    _notify();
  }

  /// İlacı kaydeder. Sonuç [status] ile bildirilir.
  Future<void> save({
    required String name,
    String? activeIngredient,
    required DateTime expiryDate,
  }) async {
    if (_status == MedicationSaveStatus.saving ||
        _status == MedicationSaveStatus.saved) {
      return;
    }

    _status = MedicationSaveStatus.saving;
    _notify();

    try {
      final scan = scanData;
      final medication = Medication(
        id: _repository.newId(_uid),
        gtin: scan?.gtin,
        name: name.trim(),
        activeIngredient: _blankToNull(activeIngredient),
        serialNumber: scan?.serialNumber,
        batchNumber: scan?.batchNumber,
        expiryDate: DateTime(expiryDate.year, expiryDate.month, expiryDate.day),
        addedVia:
            scan == null ? MedicationSource.manual : MedicationSource.scan,
        createdAt: _now(),
      );
      await _repository.save(_uid, medication);
      _status = MedicationSaveStatus.saved;
    } catch (_) {
      _status = MedicationSaveStatus.failed;
    }
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Boş ya da yalnızca boşluktan oluşan metni null yapar, diğerini kırpar.
  static String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  /// Dinleyicileri bilgilendirir; dispose edildikten sonra çağrılmaz.
  void _notify() {
    if (!_disposed) notifyListeners();
  }
}