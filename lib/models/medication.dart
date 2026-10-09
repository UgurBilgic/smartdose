// lib/models/medication.dart
//
// Kullanıcının takip ettiği bir ilaç kutusunu temsil eder
// (Firestore: users/{uid}/medications/{medicationId}).
//
// Her kayıt fiziksel bir kutuyu belirtir. Karekod okutularak eklenen
// ilaçlarda GTIN, seri no, parti no ve SKT karekoddan gelir; elle
// eklenen ilaçlarda yalnızca ad ve SKT zorunludur, diğer alanlar boş
// kalabilir.
//
// Sınıf değişmezdir (immutable). Belge kimliği [id] alanında durur ama
// belgenin içine yazılmaz. Model, GTIN gibi alanların biçimini doğrulamaz;
// karekod doğrulaması ayrıştırıcının işidir. SKT bir gün olarak saklanır,
// uyarı mantığı model dışında ele alınır. Boş alanlar belgeye yazılmaz.
// Zorunlu bir alan eksik ya da hatalıysa FormatException fırlatılır.

import '../core/utils/firestore_converters.dart';
import '../core/utils/map_readers.dart';
import 'enums/medication_source.dart';

/// Bir ilaç kutusu: kimlik bilgileri, son kullanma tarihi ve eklenme yolu.
class Medication {
  const Medication({
    required this.id,
    this.gtin,
    required this.name,
    this.activeIngredient,
    this.serialNumber,
    this.batchNumber,
    required this.expiryDate,
    required this.addedVia,
    required this.createdAt,
  });

  /// Firestore belge kimliği.
  final String id;

  /// Ürün barkod numarası (GTIN); elle eklemede yoksa null.
  final String? gtin;

  /// İlacın adı.
  final String name;

  /// Etken madde; bilinmiyorsa null.
  final String? activeIngredient;

  /// Kutunun seri numarası; elle eklemede yoksa null.
  final String? serialNumber;

  /// Kutunun parti numarası; elle eklemede yoksa null.
  final String? batchNumber;

  /// Son kullanma tarihi (gün olarak).
  final DateTime expiryDate;

  /// İlacın uygulamaya eklenme yolu: karekod ya da elle.
  final MedicationSource addedVia;

  /// Kaydın oluşturulduğu an (istemci saatiyle).
  final DateTime createdAt;

  /// Firestore belge verisinden bir [Medication] üretir.
  ///
  /// [id] belge kimliğidir, [map] içinde aranmaz. Zorunlu alan eksik ya da
  /// geçersizse [FormatException] fırlatır.
  factory Medication.fromMap(String id, Map<String, dynamic> map) {
    return Medication(
      id: id,
      gtin: MapReaders.optionalString(map, 'gtin'),
      name: MapReaders.requireString(map, 'name'),
      activeIngredient: MapReaders.optionalString(map, 'activeIngredient'),
      serialNumber: MapReaders.optionalString(map, 'serialNumber'),
      batchNumber: MapReaders.optionalString(map, 'batchNumber'),
      expiryDate: FirestoreConverters.requireDateTime(map, 'expiryDate'),
      addedVia: MedicationSource.fromName(
        MapReaders.requireString(map, 'addedVia'),
      ),
      createdAt: FirestoreConverters.requireDateTime(map, 'createdAt'),
    );
  }

  /// Firestore'a yazılacak veriyi üretir; [id] ve boş alanlar dahil edilmez.
  ///
  /// `?` işareti, değer null ise ilgili anahtarın haritaya hiç eklenmemesini
  /// sağlar.
  Map<String, dynamic> toMap() {
    return {
      'gtin': ?gtin,
      'name': name,
      'activeIngredient': ?activeIngredient,
      'serialNumber': ?serialNumber,
      'batchNumber': ?batchNumber,
      'expiryDate': FirestoreConverters.toTimestamp(expiryDate),
      'addedVia': addedVia.name,
      'createdAt': FirestoreConverters.toTimestamp(createdAt),
    };
  }

  /// Verilen alanları değiştirilmiş bir kopya döndürür.
  ///
  /// Bir alanı null'a çekmek için kullanılamaz; [id] de değiştirilemez.
  Medication copyWith({
    String? gtin,
    String? name,
    String? activeIngredient,
    String? serialNumber,
    String? batchNumber,
    DateTime? expiryDate,
    MedicationSource? addedVia,
    DateTime? createdAt,
  }) {
    return Medication(
      id: id,
      gtin: gtin ?? this.gtin,
      name: name ?? this.name,
      activeIngredient: activeIngredient ?? this.activeIngredient,
      serialNumber: serialNumber ?? this.serialNumber,
      batchNumber: batchNumber ?? this.batchNumber,
      expiryDate: expiryDate ?? this.expiryDate,
      addedVia: addedVia ?? this.addedVia,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Medication &&
          other.id == id &&
          other.gtin == gtin &&
          other.name == name &&
          other.activeIngredient == activeIngredient &&
          other.serialNumber == serialNumber &&
          other.batchNumber == batchNumber &&
          other.expiryDate == expiryDate &&
          other.addedVia == addedVia &&
          other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(
        id,
        gtin,
        name,
        activeIngredient,
        serialNumber,
        batchNumber,
        expiryDate,
        addedVia,
        createdAt,
      );
}