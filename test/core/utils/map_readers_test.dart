// test/core/utils/map_readers_test.dart
//
// MapReaders için birim testleri.

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/utils/map_readers.dart';

void main() {
  group('requireString', () {
    test('geçerli metni olduğu gibi döndürür', () {
      expect(MapReaders.requireString({'name': 'Parol'}, 'name'), 'Parol');
    });

    test('alan eksikse FormatException fırlatır', () {
      expect(() => MapReaders.requireString({}, 'name'), throwsFormatException);
    });

    test('metin boşsa FormatException fırlatır', () {
      expect(
        () => MapReaders.requireString({'name': ''}, 'name'),
        throwsFormatException,
      );
    });

    test('değer String değilse FormatException fırlatır', () {
      expect(
        () => MapReaders.requireString({'name': 42}, 'name'),
        throwsFormatException,
      );
    });
  });

  group('optionalString', () {
    test('alan yoksa ya da null ise null döner', () {
      expect(MapReaders.optionalString({}, 'note'), isNull);
      expect(MapReaders.optionalString({'note': null}, 'note'), isNull);
    });

    test('geçerli metni olduğu gibi döndürür', () {
      expect(
        MapReaders.optionalString({'note': 'tok karnına'}, 'note'),
        'tok karnına',
      );
    });

    test('değer String değilse FormatException fırlatır', () {
      expect(
        () => MapReaders.optionalString({'note': 42}, 'note'),
        throwsFormatException,
      );
    });
  });

  group('requireStringList', () {
    test('geçerli listeyi döndürür; boş liste de geçerlidir', () {
      expect(
        MapReaders.requireStringList({'times': ['08:00', '20:00']}, 'times'),
        ['08:00', '20:00'],
      );
      expect(MapReaders.requireStringList({'times': []}, 'times'), isEmpty);
    });

    test('alan eksikse FormatException fırlatır', () {
      expect(
        () => MapReaders.requireStringList({}, 'times'),
        throwsFormatException,
      );
    });

    test('değer liste değilse FormatException fırlatır', () {
      expect(
        () => MapReaders.requireStringList({'times': '08:00'}, 'times'),
        throwsFormatException,
      );
    });

    test('bir eleman String değilse FormatException fırlatır', () {
      expect(
        () => MapReaders.requireStringList({'times': ['08:00', 20]}, 'times'),
        throwsFormatException,
      );
    });
  });

  group('requireIntList', () {
    test('geçerli listeyi döndürür; boş liste de geçerlidir', () {
      expect(
        MapReaders.requireIntList({'days': [1, 3, 5]}, 'days'),
        [1, 3, 5],
      );
      expect(MapReaders.requireIntList({'days': []}, 'days'), isEmpty);
    });

    test('alan eksikse FormatException fırlatır', () {
      expect(
        () => MapReaders.requireIntList({}, 'days'),
        throwsFormatException,
      );
    });

    test('değer liste değilse FormatException fırlatır', () {
      expect(
        () => MapReaders.requireIntList({'days': 1}, 'days'),
        throwsFormatException,
      );
    });

    test('bir eleman int değilse FormatException fırlatır', () {
      expect(
        () => MapReaders.requireIntList({'days': [1, '2']}, 'days'),
        throwsFormatException,
      );
    });
  });
}