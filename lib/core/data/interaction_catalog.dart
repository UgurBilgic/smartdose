// lib/core/data/interaction_catalog.dart
//
// Uygulamayla birlikte gelen, çevrimdışı ilaç etkileşim kataloğu.
//
// Neden yerel katalog? RxNav'ın (NLM) etkileşim API'si 2 Ocak 2024'te
// kapatıldı ve ücretsiz, Türkçe bir alternatif yok. Bu yüzden sık kullanılan
// etken maddeler arasındaki, iyi bilinen etkileşimlerden oluşan küçük bir
// örnek veri seti kullanılır. Liste eksiksiz değildir ve klinik karar için
// kullanılamaz; arayüz bunu her zaman bir uyarıyla belirtir.
//
// Etken madde adları sade biçimdedir: küçük harf, Türkçe karakterler ASCII
// karşılığına çevrilmiş (InteractionChecker.normalize ile aynı kural).

import '../../models/drug_interaction.dart';

/// Etken madde için kullanılan diğer adlar (yabancı yazım, yaygın marka)
/// -> katalogdaki sade ad.
const Map<String, String> ingredientAliases = {
  'warfarin': 'varfarin',
  'coumadin': 'varfarin',
  'aspirin': 'asetilsalisilik asit',
  'acetylsalicylic acid': 'asetilsalisilik asit',
  'parol': 'parasetamol',
  'paracetamol': 'parasetamol',
  'asetaminofen': 'parasetamol',
  'lithium': 'lityum',
  'levothyroxine': 'levotiroksin',
  'colchicine': 'kolsisin',
};

/// Bilinen etkileşimler. Her çift bir kez yazılır; sıra önemsizdir.
const List<DrugInteraction> interactionCatalog = [
  // Varfarin (kan sulandırıcı)
  DrugInteraction(
    ingredientA: 'varfarin',
    ingredientB: 'asetilsalisilik asit',
    severity: InteractionSeverity.major,
    description: 'Birlikte kullanım kanama riskini belirgin şekilde artırır.',
  ),
  DrugInteraction(
    ingredientA: 'varfarin',
    ingredientB: 'ibuprofen',
    severity: InteractionSeverity.major,
    description: 'Kanama, özellikle mide-bağırsak kanaması riski artar.',
  ),
  DrugInteraction(
    ingredientA: 'varfarin',
    ingredientB: 'naproksen',
    severity: InteractionSeverity.major,
    description: 'Kanama, özellikle mide-bağırsak kanaması riski artar.',
  ),
  DrugInteraction(
    ingredientA: 'varfarin',
    ingredientB: 'diklofenak',
    severity: InteractionSeverity.major,
    description: 'Kanama, özellikle mide-bağırsak kanaması riski artar.',
  ),
  DrugInteraction(
    ingredientA: 'varfarin',
    ingredientB: 'flukonazol',
    severity: InteractionSeverity.major,
    description: 'Flukonazol varfarinin etkisini artırır; kanama riski '
        'yükselir.',
  ),
  DrugInteraction(
    ingredientA: 'varfarin',
    ingredientB: 'metronidazol',
    severity: InteractionSeverity.major,
    description: 'Metronidazol varfarinin etkisini artırır; kanama riski '
        'yükselir.',
  ),
  DrugInteraction(
    ingredientA: 'varfarin',
    ingredientB: 'amiodaron',
    severity: InteractionSeverity.major,
    description: 'Amiodaron varfarinin etkisini artırır; doz ayarı '
        'gerekebilir.',
  ),
  DrugInteraction(
    ingredientA: 'varfarin',
    ingredientB: 'parasetamol',
    severity: InteractionSeverity.moderate,
    description: 'Düzenli ve yüksek dozda parasetamol varfarinin etkisini '
        'artırabilir.',
  ),

  // Statinler
  DrugInteraction(
    ingredientA: 'simvastatin',
    ingredientB: 'klaritromisin',
    severity: InteractionSeverity.major,
    description: 'Simvastatin kan düzeyi yükselir; kas hasarı '
        '(rabdomiyoliz) riski artar.',
  ),
  DrugInteraction(
    ingredientA: 'simvastatin',
    ingredientB: 'itrakonazol',
    severity: InteractionSeverity.major,
    description: 'Simvastatin kan düzeyi yükselir; kas hasarı '
        '(rabdomiyoliz) riski artar.',
  ),
  DrugInteraction(
    ingredientA: 'simvastatin',
    ingredientB: 'amlodipin',
    severity: InteractionSeverity.moderate,
    description: 'Simvastatin düzeyi artar; yüksek simvastatin dozlarından '
        'kaçınılır.',
  ),

  // Nitratlar
  DrugInteraction(
    ingredientA: 'sildenafil',
    ingredientB: 'nitrogliserin',
    severity: InteractionSeverity.major,
    description: 'Tehlikeli derecede tansiyon düşüklüğüne yol açabilir; '
        'birlikte kullanılmaz.',
  ),
  DrugInteraction(
    ingredientA: 'sildenafil',
    ingredientB: 'izosorbid',
    severity: InteractionSeverity.major,
    description: 'Tehlikeli derecede tansiyon düşüklüğüne yol açabilir; '
        'birlikte kullanılmaz.',
  ),

  // Diğer
  DrugInteraction(
    ingredientA: 'metotreksat',
    ingredientB: 'trimetoprim',
    severity: InteractionSeverity.major,
    description: 'Kemik iliği baskılanması ve metotreksat zehirlenmesi '
        'riski artar.',
  ),
  DrugInteraction(
    ingredientA: 'lityum',
    ingredientB: 'ibuprofen',
    severity: InteractionSeverity.major,
    description: 'İbuprofen lityum düzeyini yükseltebilir; lityum '
        'zehirlenmesi riski.',
  ),
  DrugInteraction(
    ingredientA: 'spironolakton',
    ingredientB: 'ramipril',
    severity: InteractionSeverity.moderate,
    description: 'Kan potasyum düzeyi yükselebilir (hiperkalemi).',
  ),
  DrugInteraction(
    ingredientA: 'spironolakton',
    ingredientB: 'enalapril',
    severity: InteractionSeverity.moderate,
    description: 'Kan potasyum düzeyi yükselebilir (hiperkalemi).',
  ),
  DrugInteraction(
    ingredientA: 'klopidogrel',
    ingredientB: 'omeprazol',
    severity: InteractionSeverity.moderate,
    description: 'Omeprazol klopidogrelin etkisini azaltabilir.',
  ),
  DrugInteraction(
    ingredientA: 'asetilsalisilik asit',
    ingredientB: 'ibuprofen',
    severity: InteractionSeverity.moderate,
    description: 'İbuprofen aspirinin kalbi koruyucu etkisini azaltabilir; '
        'mide kanaması riski artar.',
  ),
  DrugInteraction(
    ingredientA: 'sertralin',
    ingredientB: 'tramadol',
    severity: InteractionSeverity.major,
    description: 'Serotonin sendromu ve nöbet riski artar.',
  ),
  DrugInteraction(
    ingredientA: 'fluoksetin',
    ingredientB: 'tramadol',
    severity: InteractionSeverity.major,
    description: 'Serotonin sendromu ve nöbet riski artar.',
  ),
  DrugInteraction(
    ingredientA: 'levotiroksin',
    ingredientB: 'kalsiyum',
    severity: InteractionSeverity.moderate,
    description: 'Kalsiyum levotiroksin emilimini azaltır; en az 4 saat '
        'arayla alınmalı.',
  ),
  DrugInteraction(
    ingredientA: 'levotiroksin',
    ingredientB: 'demir',
    severity: InteractionSeverity.moderate,
    description: 'Demir levotiroksin emilimini azaltır; en az 4 saat arayla '
        'alınmalı.',
  ),
  DrugInteraction(
    ingredientA: 'siprofloksasin',
    ingredientB: 'kalsiyum',
    severity: InteractionSeverity.moderate,
    description: 'Kalsiyum siprofloksasin emilimini azaltır; ayrı saatlerde '
        'alınmalı.',
  ),
  DrugInteraction(
    ingredientA: 'siprofloksasin',
    ingredientB: 'demir',
    severity: InteractionSeverity.moderate,
    description: 'Demir siprofloksasin emilimini azaltır; ayrı saatlerde '
        'alınmalı.',
  ),
  DrugInteraction(
    ingredientA: 'digoksin',
    ingredientB: 'amiodaron',
    severity: InteractionSeverity.major,
    description: 'Amiodaron digoksin düzeyini yükseltir; zehirlenme riski.',
  ),
  DrugInteraction(
    ingredientA: 'allopurinol',
    ingredientB: 'azatioprin',
    severity: InteractionSeverity.major,
    description: 'Azatioprin düzeyi yükselir; ciddi kemik iliği '
        'baskılanması riski.',
  ),
  DrugInteraction(
    ingredientA: 'kolsisin',
    ingredientB: 'klaritromisin',
    severity: InteractionSeverity.major,
    description: 'Kolşisin düzeyi yükselir; ciddi zehirlenme riski.',
  ),
  DrugInteraction(
    ingredientA: 'teofilin',
    ingredientB: 'siprofloksasin',
    severity: InteractionSeverity.major,
    description: 'Teofilin düzeyi yükselir; nöbet ve ritim bozukluğu riski.',
  ),
  DrugInteraction(
    ingredientA: 'karbamazepin',
    ingredientB: 'klaritromisin',
    severity: InteractionSeverity.major,
    description: 'Karbamazepin düzeyi yükselir; zehirlenme belirtileri '
        'görülebilir.',
  ),
];
