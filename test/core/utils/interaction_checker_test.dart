// test/core/utils/interaction_checker_test.dart
//
// InteractionChecker testleri: metin sadeleştirme, etken madde tanıma
// (etken madde alanı, ad, diğer adlar), çift eşleştirme ve sıralama.

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/utils/interaction_checker.dart';
import 'package:smartdose/models/drug_interaction.dart';
import 'package:smartdose/models/enums/medication_source.dart';
import 'package:smartdose/models/medication.dart';

Medication _medication(String id, String name, {String? ingredient}) =>
    Medication(
      id: id,
      name: name,
      activeIngredient: ingredient,
      expiryDate: DateTime(2027, 3, 31),
      addedVia: MedicationSource.manual,
      createdAt: DateTime(2026, 10, 18, 9),
    );

void main() {
  const checker = InteractionChecker();

  group('normalize', () {
    test('Türkçe büyük harfleri ve karakterleri sadeleştirir', () {
      expect(InteractionChecker.normalize('KOLŞİSİN'), 'kolsisin');
      expect(InteractionChecker.normalize('IŞIK'), 'isik');
    });

    test('rakam ve noktalama boşluğa döner', () {
      expect(
        InteractionChecker.normalize('Parasetamol 500 mg, tablet'),
        'parasetamol mg tablet',
      );
    });
  });

  group('ingredientsOf', () {
    test('etken madde alanından tanır', () {
      final medication =
          _medication('a', 'Coraspin', ingredient: 'Asetilsalisilik asit');
      expect(checker.ingredientsOf(medication), {'asetilsalisilik asit'});
    });

    test('etken madde boşsa addan ve diğer addan tanır', () {
      expect(checker.ingredientsOf(_medication('a', 'Aspirin 100 mg')),
          {'asetilsalisilik asit'});
      expect(checker.ingredientsOf(_medication('b', 'VARFARİN')),
          {'varfarin'});
    });

    test('kelimenin parçasını eşleştirmez', () {
      // "demirci" içinde "demir" geçer ama ayrı kelime değildir.
      expect(checker.ingredientsOf(_medication('a', 'Demirci Şurubu')),
          isEmpty);
    });
  });

  group('check', () {
    test('bilinen çifti sıra fark etmeksizin bulur', () {
      final aspirin = _medication('a', 'Aspirin');
      final warfarin = _medication('b', 'Coumadin', ingredient: 'Varfarin');

      final warnings = checker.check([aspirin, warfarin]);

      expect(warnings, hasLength(1));
      expect(warnings.single.first, aspirin);
      expect(warnings.single.second, warfarin);
      expect(warnings.single.interaction.severity, InteractionSeverity.major);
    });

    test('etkileşimsiz ilaçlar için boş liste döner', () {
      final warnings = checker.check([
        _medication('a', 'Parol'),
        _medication('b', 'Omeprazol'),
      ]);
      expect(warnings, isEmpty);
    });

    test('ilaç kendisiyle eşleştirilmez', () {
      // Tek ilaçta iki etkileşen madde (kombinasyon ürünü) uyarı üretmez.
      final warnings = checker.check([
        _medication('a', 'Kombine', ingredient: 'varfarin ibuprofen'),
      ]);
      expect(warnings, isEmpty);
    });

    test('ciddi etkileşimler önce gelir', () {
      const catalog = [
        DrugInteraction(
          ingredientA: 'x',
          ingredientB: 'y',
          severity: InteractionSeverity.moderate,
          description: 'orta',
        ),
        DrugInteraction(
          ingredientA: 'y',
          ingredientB: 'z',
          severity: InteractionSeverity.major,
          description: 'ciddi',
        ),
      ];
      const custom = InteractionChecker(catalog: catalog, aliases: {});

      final warnings = custom.check([
        _medication('1', 'x'),
        _medication('2', 'y'),
        _medication('3', 'z'),
      ]);

      expect(warnings.map((w) => w.interaction.description),
          ['ciddi', 'orta']);
    });
  });
}
