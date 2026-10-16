// lib/core/utils/gs1_parser.dart
//
// ITS karekodunun (GS1 DataMatrix) çözümleyicisi.
//
// Desteklenen alanlar (Application Identifier):
//  - 01: GTIN (14 hane, sağdaki kontrol hanesi doğrulanır)
//  - 17: son kullanma tarihi (YYMMDD; gün 00 ise ayın son günü)
//  - 10: parti numarası (değişken uzunluk, en çok 20 karakter)
//  - 21: seri numarası (değişken uzunluk, en çok 20 karakter)
//
// İki biçim okunur: ham biçim (değişken alanlar GS karakteriyle, 0x1D, biter;
// başta `]d2` gibi sembol kimliği olabilir) ve parantezli biçim
// `(01)...(17)...`. Alanlar herhangi bir sırada gelebilir.
//
// Sınırlama: ham biçimde GS ayırıcısı okuyucudan gelmezse, değişken bir alanı
// izleyen alan ona katılır. Bu durumda uzunluk sınırı aşılırsa hata verilir.
//
// Hatalı ya da desteklenmeyen veride FormatException fırlatılır.

/// Karekoddan çıkarılan ilaç bilgisi.
final class Gs1Data {
  const Gs1Data({
    required this.gtin,
    this.serialNumber,
    this.batchNumber,
    this.expiryDate,
  });

  /// 14 haneli GTIN.
  final String gtin;

  /// Seri numarası; kodda yoksa null.
  final String? serialNumber;

  /// Parti numarası; kodda yoksa null.
  final String? batchNumber;

  /// Son kullanma günü (yerel saat, saat bilgisi yok); kodda yoksa null.
  final DateTime? expiryDate;

  @override
  bool operator ==(Object other) =>
      other is Gs1Data &&
      other.gtin == gtin &&
      other.serialNumber == serialNumber &&
      other.batchNumber == batchNumber &&
      other.expiryDate == expiryDate;

  @override
  int get hashCode => Object.hash(gtin, serialNumber, batchNumber, expiryDate);

  @override
  String toString() => 'Gs1Data(gtin: $gtin, serialNumber: $serialNumber, '
      'batchNumber: $batchNumber, expiryDate: $expiryDate)';
}

/// GS1 metnini [Gs1Data]'ya çeviren yardımcı.
abstract final class Gs1Parser {
  /// Değişken uzunluklu alanları bitiren grup ayırıcı karakter.
  static const String _groupSeparator = '\x1D';

  /// Değişken uzunluklu alanların en büyük uzunluğu.
  static const int _maxVariableLength = 20;

  /// Okuyucunun başa eklediği sembol kimliği (ör. `]d2`).
  static final RegExp _symbologyPrefix = RegExp(r'^\][A-Za-z][0-9A-Za-z]');

  /// Parantezli biçimdeki tek bir alan: `(AI)değer`.
  static final RegExp _bracketedField = RegExp(r'\((\d{2})\)([^(]*)');

  static final RegExp _gtinPattern = RegExp(r'^\d{14}$');
  static final RegExp _datePattern = RegExp(r'^\d{6}$');

  /// [raw] metnini çözer. Çözülemezse FormatException fırlatır.
  static Gs1Data parse(String raw) {
    final text = raw.trim().replaceFirst(_symbologyPrefix, '');
    if (text.isEmpty) {
      throw const FormatException('Karekod metni boş.');
    }

    final fields =
        text.startsWith('(') ? _splitBracketed(text) : _splitRaw(text);
    return _build(fields);
  }

  /// Parantezli biçimi AI -> değer eşlemesine ayırır.
  static Map<String, String> _splitBracketed(String text) {
    final fields = <String, String>{};
    var covered = 0;

    for (final match in _bracketedField.allMatches(text)) {
      covered += match.end - match.start;
      _put(fields, match.group(1)!, match.group(2)!);
    }
    if (covered != text.length) {
      throw const FormatException('Parantezli karekod biçimi geçersiz.');
    }
    return fields;
  }

  /// Ham biçimi AI -> değer eşlemesine ayırır.
  static Map<String, String> _splitRaw(String text) {
    final fields = <String, String>{};
    var index = 0;

    while (index < text.length) {
      // Değişken alandan sonra gelen ayırıcılar atlanır.
      if (text[index] == _groupSeparator) {
        index++;
        continue;
      }
      if (index + 2 > text.length) {
        throw const FormatException('Karekod beklenmedik biçimde bitti.');
      }

      final ai = text.substring(index, index + 2);
      index += 2;

      final int end;
      if (ai == '01') {
        end = index + 14;
      } else if (ai == '17') {
        end = index + 6;
      } else if (ai == '10' || ai == '21') {
        final separator = text.indexOf(_groupSeparator, index);
        end = separator == -1 ? text.length : separator;
      } else {
        throw FormatException('Desteklenmeyen alan kodu: $ai');
      }

      if (end > text.length) {
        throw FormatException('$ai alanı eksik.');
      }
      _put(fields, ai, text.substring(index, end));
      index = end;
    }
    return fields;
  }

  /// Alanı ekler; tekrar eden ya da boş alan hatadır.
  static void _put(Map<String, String> fields, String ai, String value) {
    if (value.isEmpty) {
      throw FormatException('$ai alanı boş.');
    }
    if (fields.containsKey(ai)) {
      throw FormatException('$ai alanı birden fazla kez geçiyor.');
    }
    fields[ai] = value;
  }

  /// Ayrılmış alanları doğrulayıp [Gs1Data] üretir.
  static Gs1Data _build(Map<String, String> fields) {
    final gtin = fields['01'];
    if (gtin == null) {
      throw const FormatException('GTIN (01) alanı bulunamadı.');
    }
    if (!_gtinPattern.hasMatch(gtin) || !_hasValidCheckDigit(gtin)) {
      throw FormatException('GTIN geçersiz: $gtin');
    }

    final batch = fields['10'];
    final serial = fields['21'];
    for (final value in [batch, serial]) {
      if (value != null && value.length > _maxVariableLength) {
        throw const FormatException('Alan 20 karakterden uzun.');
      }
    }

    final expiry = fields['17'];
    return Gs1Data(
      gtin: gtin,
      batchNumber: batch,
      serialNumber: serial,
      expiryDate: expiry == null ? null : _parseDate(expiry),
    );
  }

  /// GS1 mod-10 kontrol hanesini doğrular (ilk 13 hane, 3-1-3-1 ağırlıkları).
  static bool _hasValidCheckDigit(String gtin) {
    var sum = 0;
    for (var i = 0; i < 13; i++) {
      final digit = gtin.codeUnitAt(i) - 0x30;
      sum += digit * (i.isEven ? 3 : 1);
    }
    return (10 - sum % 10) % 10 == gtin.codeUnitAt(13) - 0x30;
  }

  /// YYMMDD tarihini çözer; gün 00 ise ayın son günüdür.
  static DateTime _parseDate(String value) {
    if (!_datePattern.hasMatch(value)) {
      throw FormatException('Tarih geçersiz: $value');
    }

    final year = 2000 + int.parse(value.substring(0, 2));
    final month = int.parse(value.substring(2, 4));
    var day = int.parse(value.substring(4, 6));

    if (month < 1 || month > 12) {
      throw FormatException('Tarih geçersiz: $value');
    }
    if (day == 0) {
      day = DateTime(year, month + 1, 0).day;
    }

    // Taşan günler (ör. 30 Şubat) bir sonraki aya kayar; bunu yakala.
    final date = DateTime(year, month, day);
    if (date.month != month || date.day != day) {
      throw FormatException('Tarih geçersiz: $value');
    }
    return date;
  }
}