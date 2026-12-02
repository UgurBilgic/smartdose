// test/models/drug_interaction_test.dart
//
// DrugInteraction eşitlik testleri.

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/models/drug_interaction.dart';

void main() {
  const interaction = DrugInteraction(
    ingredientA: 'varfarin',
    ingredientB: 'ibuprofen',
    severity: InteractionSeverity.major,
    description: 'Kanama riski artar.',
  );

  test('aynı alanlı iki kayıt eşittir', () {
    const same = DrugInteraction(
      ingredientA: 'varfarin',
      ingredientB: 'ibuprofen',
      severity: InteractionSeverity.major,
      description: 'Kanama riski artar.',
    );
    expect(interaction, same);
    expect(interaction.hashCode, same.hashCode);
  });

  test('ciddiyet farklıysa eşit değildir', () {
    const other = DrugInteraction(
      ingredientA: 'varfarin',
      ingredientB: 'ibuprofen',
      severity: InteractionSeverity.moderate,
      description: 'Kanama riski artar.',
    );
    expect(interaction, isNot(other));
  });
}
