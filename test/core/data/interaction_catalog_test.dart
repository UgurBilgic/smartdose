// test/core/data/interaction_catalog_test.dart
//
// Yerel etkileşim kataloğunun tutarlılık testleri: adlar sade biçimde,
// çiftler tekrarsız, açıklamalar dolu, diğer adlar katalogdaki bir maddeye
// çıkıyor.

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/data/interaction_catalog.dart';
import 'package:smartdose/core/utils/interaction_checker.dart';

void main() {
  test('etken madde adları sade biçimde ve çiftler farklı', () {
    for (final interaction in interactionCatalog) {
      final a = interaction.ingredientA;
      final b = interaction.ingredientB;
      expect(InteractionChecker.normalize(a), a);
      expect(InteractionChecker.normalize(b), b);
      expect(a, isNot(b));
      expect(interaction.description.trim(), isNotEmpty);
    }
  });

  test('aynı çift iki kez yazılmamış', () {
    final pairs = <String>{};
    for (final interaction in interactionCatalog) {
      final key = ([interaction.ingredientA, interaction.ingredientB]..sort())
          .join('|');
      expect(pairs.add(key), isTrue, reason: 'tekrar eden çift: $key');
    }
  });

  test('diğer adlar katalogdaki bir maddeye çıkar', () {
    final ingredients = {
      for (final i in interactionCatalog) ...[i.ingredientA, i.ingredientB],
    };
    ingredientAliases.forEach((alias, ingredient) {
      expect(InteractionChecker.normalize(alias), alias);
      expect(ingredients, contains(ingredient), reason: alias);
    });
  });
}
