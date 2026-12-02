// lib/core/utils/interaction_checker.dart
//
// Kullanıcının ilaç listesindeki olası etkileşimleri bulan saf hesaplayıcı.
//
// Her ilacın etken madde alanı ve adı sade biçime çevrilir (küçük harf,
// Türkçe karakterler ASCII, harf dışı her şey boşluk) ve katalogdaki etken
// maddeler ile diğer adlar (alias) bütün kelime olarak aranır. Böylece
// "Parasetamol 500 mg", "VARFARİN" ya da yalnızca adı "Aspirin" olan ilaç da
// tanınır. Her ilaç çifti katalogla karşılaştırılır; sonuçta ciddi
// etkileşimler önce gelir.
//
// Ağ ve platform bağımlılığı yoktur; birim testleriyle doğrulanır.

import 'package:flutter/foundation.dart';

import '../../models/drug_interaction.dart';
import '../../models/medication.dart';
import '../data/interaction_catalog.dart';

/// İki ilaç arasında bulunan bir etkileşim.
@immutable
class InteractionWarning {
  const InteractionWarning({
    required this.first,
    required this.second,
    required this.interaction,
  });

  /// Etkileşimdeki birinci ilaç (listede önce gelen).
  final Medication first;

  /// Etkileşimdeki ikinci ilaç.
  final Medication second;

  /// Katalogdaki etkileşim kaydı.
  final DrugInteraction interaction;

  @override
  bool operator ==(Object other) =>
      other is InteractionWarning &&
      other.first == first &&
      other.second == second &&
      other.interaction == interaction;

  @override
  int get hashCode => Object.hash(first, second, interaction);
}

/// İlaç listesindeki etkileşimleri katalogdan bulur.
class InteractionChecker {
  /// [catalog] ve [aliases] verilmezse uygulamanın yerel kataloğu kullanılır.
  const InteractionChecker({
    this.catalog = interactionCatalog,
    this.aliases = ingredientAliases,
  });

  /// Bilinen etkileşimler.
  final List<DrugInteraction> catalog;

  /// Diğer ad -> sade etken madde adı.
  final Map<String, String> aliases;

  /// Türkçe karakterlerin ASCII karşılıkları (küçük harfe çevrildikten sonra).
  static const Map<String, String> _asciiFolds = {
    'ı': 'i',
    'ş': 's',
    'ç': 'c',
    'ğ': 'g',
    'ö': 'o',
    'ü': 'u',
    'â': 'a',
    'î': 'i',
    'û': 'u',
  };

  static final RegExp _nonLetters = RegExp('[^a-z]+');

  /// Metni karşılaştırma biçimine çevirir: Türkçe kurala göre küçük harf,
  /// ASCII karşılıklar, harf dışı karakterler tek boşluk.
  static String normalize(String text) {
    // Dart'ın toLowerCase'i Türkçe "İ" ve "I"yı doğru çevirmez; önce elle.
    final lower =
        text.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
    final buffer = StringBuffer();
    for (final char in lower.split('')) {
      buffer.write(_asciiFolds[char] ?? char);
    }
    return buffer.toString().replaceAll(_nonLetters, ' ').trim();
  }

  /// [medication] içinde tanınan sade etken madde adları.
  Set<String> ingredientsOf(Medication medication) {
    final raw = '${medication.activeIngredient ?? ''} ${medication.name}';
    // Baş ve sondaki boşluk, bütün kelime aramasını kolaylaştırır.
    final text = ' ${normalize(raw)} ';
    final found = <String>{};

    bool containsWord(String word) => text.contains(' $word ');

    for (final interaction in catalog) {
      if (containsWord(interaction.ingredientA)) {
        found.add(interaction.ingredientA);
      }
      if (containsWord(interaction.ingredientB)) {
        found.add(interaction.ingredientB);
      }
    }
    aliases.forEach((alias, ingredient) {
      if (containsWord(alias)) found.add(ingredient);
    });
    return found;
  }

  /// [medications] içindeki her ilaç çifti için bulunan etkileşimler; ciddi
  /// olanlar önce, eşit ciddiyette listedeki sıraya göre.
  List<InteractionWarning> check(List<Medication> medications) {
    final ingredients = [for (final m in medications) ingredientsOf(m)];
    final warnings = <InteractionWarning>[];

    for (var i = 0; i < medications.length; i++) {
      if (ingredients[i].isEmpty) continue;
      for (var j = i + 1; j < medications.length; j++) {
        if (ingredients[j].isEmpty) continue;
        for (final interaction in catalog) {
          final a = interaction.ingredientA;
          final b = interaction.ingredientB;
          final matches =
              (ingredients[i].contains(a) && ingredients[j].contains(b)) ||
                  (ingredients[i].contains(b) && ingredients[j].contains(a));
          if (matches) {
            warnings.add(InteractionWarning(
              first: medications[i],
              second: medications[j],
              interaction: interaction,
            ));
          }
        }
      }
    }

    // Kararlı sıralama: enum sırası major, moderate.
    final indexed = warnings.asMap().entries.toList()
      ..sort((x, y) {
        final bySeverity = x.value.interaction.severity.index
            .compareTo(y.value.interaction.severity.index);
        return bySeverity != 0 ? bySeverity : x.key.compareTo(y.key);
      });
    return [for (final entry in indexed) entry.value];
  }
}
