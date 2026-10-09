// lib/models/schedule.dart
//
// Bir ilacın doz planını temsil eder
// (Firestore: users/{uid}/schedules/{scheduleId}).
//
// Plan; hangi ilaç için, hangi saatlerde, haftanın hangi günlerinde ve
// hangi tarih aralığında doz alınacağını belirtir. [endDate] boşsa plan
// süresizdir.
//
// Sınıf değişmezdir (immutable). Belge kimliği [id] alanında durur ama
// belgenin içine yazılmaz. Tarihler gün olarak saklanır.
//
// Doğrulama yalnızca fromMap içinde, yani veri sınırında yapılır:
//  - times: iki haneli "HH:mm" metinleri (00:00-23:59), boş olamaz,
//    tekrar edemez; kaydedildiği sırayla korunur.
//  - daysOfWeek: 1-7 arası tamsayılar (DateTime.monday = 1 ... sunday = 7),
//    boş olamaz, tekrar edemez. "Her gün" için 1-7'nin tamamı yazılır.
//  - endDate, startDate'ten önce olamaz.
// Kurucu bu değerleri denetlemez; kullanıcı girişinin doğrulanması
// ViewModel ve form katmanının işidir. Hatalı veride FormatException
// fırlatılır. Boş alanlar belgeye yazılmaz.

import 'package:flutter/foundation.dart';

import '../core/utils/firestore_converters.dart';
import '../core/utils/map_readers.dart';

/// Bir ilaç için doz planı: saatler, günler ve geçerlilik aralığı.
class Schedule {
  const Schedule({
    required this.id,
    required this.medicationId,
    required this.times,
    required this.daysOfWeek,
    required this.startDate,
    this.endDate,
    this.doseNote,
  });

  /// Firestore belge kimliği.
  final String id;

  /// Planın bağlı olduğu ilacın (Medication) belge kimliği.
  final String medicationId;

  /// Günlük doz saatleri, "HH:mm" biçiminde (örneğin "08:00").
  final List<String> times;

  /// Dozun alınacağı günler: 1 (pazartesi) ile 7 (pazar) arası.
  final List<int> daysOfWeek;

  /// Planın başladığı gün.
  final DateTime startDate;

  /// Planın bittiği gün; boşsa plan süresiz.
  final DateTime? endDate;

  /// Dozla ilgili kullanıcı notu (örneğin "tok karnına"); yoksa null.
  final String? doseNote;

  /// "HH:mm" biçimi: saat 00-23, dakika 00-59, her ikisi de iki haneli.
  static final RegExp _timePattern = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

  /// Firestore belge verisinden bir [Schedule] üretir.
  ///
  /// [id] belge kimliğidir, [map] içinde aranmaz. Zorunlu alan eksik ya da
  /// geçersizse [FormatException] fırlatır.
  factory Schedule.fromMap(String id, Map<String, dynamic> map) {
    final startDate = FirestoreConverters.requireDateTime(map, 'startDate');
    final endDate = FirestoreConverters.optionalDateTime(map, 'endDate');

    if (endDate != null && endDate.isBefore(startDate)) {
      throw const FormatException(
        'Bitiş tarihi başlangıç tarihinden önce olamaz: endDate',
      );
    }

    return Schedule(
      id: id,
      medicationId: MapReaders.requireString(map, 'medicationId'),
      times: _readTimes(map),
      daysOfWeek: _readDaysOfWeek(map),
      startDate: startDate,
      endDate: endDate,
      doseNote: MapReaders.optionalString(map, 'doseNote'),
    );
  }

  /// Firestore'a yazılacak veriyi üretir; [id] ve boş alanlar dahil edilmez.
  ///
  /// `?` işareti, değer null ise ilgili anahtarın haritaya hiç eklenmemesini
  /// sağlar.
  Map<String, dynamic> toMap() {
    return {
      'medicationId': medicationId,
      'times': [...times],
      'daysOfWeek': [...daysOfWeek],
      'startDate': FirestoreConverters.toTimestamp(startDate),
      'endDate': ?FirestoreConverters.toTimestampOrNull(endDate),
      'doseNote': ?doseNote,
    };
  }

  /// Verilen alanları değiştirilmiş bir kopya döndürür.
  ///
  /// Bir alanı null'a çekmek için kullanılamaz; [id] de değiştirilemez.
  Schedule copyWith({
    String? medicationId,
    List<String>? times,
    List<int>? daysOfWeek,
    DateTime? startDate,
    DateTime? endDate,
    String? doseNote,
  }) {
    return Schedule(
      id: id,
      medicationId: medicationId ?? this.medicationId,
      times: times ?? this.times,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      doseNote: doseNote ?? this.doseNote,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Schedule &&
          other.id == id &&
          other.medicationId == medicationId &&
          listEquals(other.times, times) &&
          listEquals(other.daysOfWeek, daysOfWeek) &&
          other.startDate == startDate &&
          other.endDate == endDate &&
          other.doseNote == doseNote;

  @override
  int get hashCode => Object.hash(
        id,
        medicationId,
        Object.hashAll(times),
        Object.hashAll(daysOfWeek),
        startDate,
        endDate,
        doseNote,
      );

  /// Doz saatlerini okur ve doğrular; değiştirilemez bir liste döndürür.
  static List<String> _readTimes(Map<String, dynamic> map) {
    final times = MapReaders.requireStringList(map, 'times');

    if (times.isEmpty) {
      throw const FormatException('En az bir doz saati gerekli: times');
    }
    for (final time in times) {
      if (!_timePattern.hasMatch(time)) {
        throw FormatException('Geçersiz saat biçimi (HH:mm beklenir): $time');
      }
    }
    if (times.toSet().length != times.length) {
      throw const FormatException('Doz saatleri tekrar edemez: times');
    }
    return List.unmodifiable(times);
  }

  /// Hafta günlerini okur ve doğrular; değiştirilemez bir liste döndürür.
  static List<int> _readDaysOfWeek(Map<String, dynamic> map) {
    final days = MapReaders.requireIntList(map, 'daysOfWeek');

    if (days.isEmpty) {
      throw const FormatException('En az bir gün gerekli: daysOfWeek');
    }
    for (final day in days) {
      if (day < DateTime.monday || day > DateTime.sunday) {
        throw FormatException('Gün 1 ile 7 arasında olmalı: $day');
      }
    }
    if (days.toSet().length != days.length) {
      throw const FormatException('Günler tekrar edemez: daysOfWeek');
    }
    return List.unmodifiable(days);
  }
}