// lib/models/drug_interaction.dart
//
// İki etken madde arasındaki bilinen bir etkileşimi tanımlayan model.
//
// Etkileşimler uygulamayla birlikte gelen yerel katalogdan okunur
// (core/data/interaction_catalog.dart); Firestore'a yazılmaz. RxNav'ın
// etkileşim API'si Ocak 2024'te kapatıldığı için çevrimdışı, sınırlı bir
// örnek veri seti kullanılır.
//
// Etken madde adları karşılaştırmada kullanılan sade biçimde tutulur:
// küçük harf, Türkçe karakterler ASCII karşılığına çevrilmiş
// (ör. "kolşisin" -> "kolsisin"). Açıklama, kullanıcıya gösterilen veridir.

import 'package:flutter/foundation.dart';

/// Etkileşimin ciddiyeti.
enum InteractionSeverity {
  /// Birlikte kullanımdan kaçınılmalı ya da yakın takip gerekir.
  major,

  /// Önlem (ara verme, doz ayarı, takip) gerekir.
  moderate,
}

/// İki etken madde arasındaki tek bir etkileşim.
@immutable
class DrugInteraction {
  const DrugInteraction({
    required this.ingredientA,
    required this.ingredientB,
    required this.severity,
    required this.description,
  });

  /// Birinci etken madde (sade biçim).
  final String ingredientA;

  /// İkinci etken madde (sade biçim).
  final String ingredientB;

  /// Etkileşimin ciddiyeti.
  final InteractionSeverity severity;

  /// Kullanıcıya gösterilen kısa açıklama (Türkçe).
  final String description;

  @override
  bool operator ==(Object other) =>
      other is DrugInteraction &&
      other.ingredientA == ingredientA &&
      other.ingredientB == ingredientB &&
      other.severity == severity &&
      other.description == description;

  @override
  int get hashCode =>
      Object.hash(ingredientA, ingredientB, severity, description);
}
