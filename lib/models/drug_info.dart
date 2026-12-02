// lib/models/drug_info.dart
//
// İlaç kataloğunda bir barkoda karşılık gelen ürün bilgisi.
//
// Katalog, TİTCK'nın yayımladığı ilaç listesinden üretilen ve uygulamayla
// birlikte gelen bir dosyadır (assets/data/drug_catalog.json). Karekod ilaç
// adını taşımadığı için ad ve etken madde buradan bulunur. Firestore'a
// yazılmaz; yalnızca formu önceden doldurmak için kullanılır.

import 'package:flutter/foundation.dart';

/// Katalogdaki bir ilacın adı ve etken maddesi.
@immutable
class DrugInfo {
  const DrugInfo({required this.name, this.activeIngredient});

  /// Ürün adı (ör. "PAROL 500 MG 20 TABLET").
  final String name;

  /// Etken madde; katalogda yoksa null.
  final String? activeIngredient;

  @override
  bool operator ==(Object other) =>
      other is DrugInfo &&
      other.name == name &&
      other.activeIngredient == activeIngredient;

  @override
  int get hashCode => Object.hash(name, activeIngredient);
}
