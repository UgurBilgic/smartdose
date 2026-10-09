// lib/models/dose_log.dart
//
// Planlanmış bir dozun sonucunu temsil eder
// (Firestore: users/{uid}/doseLogs/{logId}).
//
// Kayıt, [scheduledAt] anında alınması gereken dozun alındığını, atlandığını
// ya da kaçırıldığını belirtir. "Bekliyor" durumu saklanmaz; arayüzde
// türetilir. Uyum istatistikleri bu kayıtlardan hesaplanır.
//
// Sınıf değişmezdir (immutable). Belge kimliği [id] alanında durur ama
// belgenin içine yazılmaz.
//
// [actedAt], kullanıcının işlem yaptığı anı gösterir ve yalnızca fromMap
// içinde, yani veri sınırında denetlenir:
//  - taken ve skipped: actedAt zorunludur.
//  - missed: kayıt kullanıcı işlem yapmadığı için uygulama tarafından
//    oluşturulur, actedAt boş olmak zorundadır.
// Kullanıcı kaçırılmış bir dozu sonradan "aldım" işaretlerse aynı kayıt
// taken olur ve actedAt dolar. actedAt, scheduledAt'tan önce olabilir;
// doz saatinden biraz önce alınması hata sayılmaz.
//
// Kurucu bu kuralı denetlemez; durumu doğru değiştirmek ViewModel ve
// repository'nin işidir. Hatalı veride FormatException fırlatılır. Boş
// alanlar belgeye yazılmaz.

import '../core/utils/firestore_converters.dart';
import '../core/utils/map_readers.dart';
import 'enums/dose_status.dart';

/// Bir dozun kaydı: hangi plan, hangi an ve sonuç ne oldu.
class DoseLog {
  const DoseLog({
    required this.id,
    required this.scheduleId,
    required this.medicationId,
    required this.scheduledAt,
    required this.status,
    this.actedAt,
  });

  /// Firestore belge kimliği.
  final String id;

  /// Dozun ait olduğu planın (Schedule) belge kimliği.
  final String scheduleId;

  /// Dozun ait olduğu ilacın (Medication) belge kimliği.
  final String medicationId;

  /// Dozun alınması gereken kesin an (tarih ve saat birlikte).
  final DateTime scheduledAt;

  /// Dozun sonucu: alındı, atlandı ya da kaçırıldı.
  final DoseStatus status;

  /// Kullanıcının işlemi yaptığı an; kaçırılan dozlarda null.
  final DateTime? actedAt;

  /// Firestore belge verisinden bir [DoseLog] üretir.
  ///
  /// [id] belge kimliğidir, [map] içinde aranmaz. Zorunlu alan eksik ya da
  /// geçersizse, ayrıca [actedAt] durumla uyuşmuyorsa [FormatException]
  /// fırlatır.
  factory DoseLog.fromMap(String id, Map<String, dynamic> map) {
    final status = DoseStatus.fromName(MapReaders.requireString(map, 'status'));
    final actedAt = FirestoreConverters.optionalDateTime(map, 'actedAt');

    _validateActedAt(status, actedAt);

    return DoseLog(
      id: id,
      scheduleId: MapReaders.requireString(map, 'scheduleId'),
      medicationId: MapReaders.requireString(map, 'medicationId'),
      scheduledAt: FirestoreConverters.requireDateTime(map, 'scheduledAt'),
      status: status,
      actedAt: actedAt,
    );
  }

  /// Firestore'a yazılacak veriyi üretir; [id] ve boş alanlar dahil edilmez.
  ///
  /// `?` işareti, değer null ise ilgili anahtarın haritaya hiç eklenmemesini
  /// sağlar.
  Map<String, dynamic> toMap() {
    return {
      'scheduleId': scheduleId,
      'medicationId': medicationId,
      'scheduledAt': FirestoreConverters.toTimestamp(scheduledAt),
      'status': status.name,
      'actedAt': ?FirestoreConverters.toTimestampOrNull(actedAt),
    };
  }

  /// Verilen alanları değiştirilmiş bir kopya döndürür.
  ///
  /// Bir alanı null'a çekmek için kullanılamaz; [id] de değiştirilemez.
  /// Kaçırılmış bir dozu alınmış yapmak için durum ve [actedAt] birlikte
  /// verilmelidir.
  DoseLog copyWith({
    String? scheduleId,
    String? medicationId,
    DateTime? scheduledAt,
    DoseStatus? status,
    DateTime? actedAt,
  }) {
    return DoseLog(
      id: id,
      scheduleId: scheduleId ?? this.scheduleId,
      medicationId: medicationId ?? this.medicationId,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      status: status ?? this.status,
      actedAt: actedAt ?? this.actedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DoseLog &&
          other.id == id &&
          other.scheduleId == scheduleId &&
          other.medicationId == medicationId &&
          other.scheduledAt == scheduledAt &&
          other.status == status &&
          other.actedAt == actedAt;

  @override
  int get hashCode =>
      Object.hash(id, scheduleId, medicationId, scheduledAt, status, actedAt);

  /// [actedAt] alanının durumla uyumlu olduğunu doğrular.
  static void _validateActedAt(DoseStatus status, DateTime? actedAt) {
    switch (status) {
      case DoseStatus.taken:
      case DoseStatus.skipped:
        if (actedAt == null) {
          throw FormatException(
            'Alınan ya da atlanan dozda işlem anı gerekli: actedAt '
            '(durum: ${status.name})',
          );
        }
      case DoseStatus.missed:
        if (actedAt != null) {
          throw const FormatException(
            'Kaçırılan dozda işlem anı boş olmalı: actedAt',
          );
        }
    }
  }
}