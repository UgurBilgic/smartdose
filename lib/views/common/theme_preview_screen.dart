// lib/views/common/theme_preview_screen.dart
//
// GEÇİCİ ekran: Tasarım sisteminin telefonda doğru göründüğünü kontrol etmek
// için kullanılır. Başlıkları, butonları, kartı, metin alanını ve dört doz
// durumu etiketini gösterir. Temayı doğruladıktan sonra silinecek.
//
// Doz durumu ve buton metinleri yerelleştirme dosyasından (.arb) okunur;
// yalnızca bu geçici ekrana özel başlıklar düz yazıdır, çünkü ekranla
// birlikte silinecekler.
//
// Üst çubuk (saat/pil alanı) çakışmasını AppBar kendisi yönetir; gövde ise
// SafeArea içinde olduğu için alt gezinme çubuğuna da taşmaz.

import 'package:flutter/material.dart';

import '../../core/theme/status_colors.dart';
import '../../l10n/app_localizations.dart';
import 'widgets/status_chip.dart';

/// Tema önizleme ekranı (geçici).
class ThemePreviewScreen extends StatelessWidget {
  const ThemePreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final status = StatusColors.of(context);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Tema önizleme')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l10n.today, style: textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(
              'Gövde yazısı en az 16 sp okunur.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),

            // Örnek ilaç kartı.
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Metformin 500 mg', style: textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text('Saat 08:00', style: textTheme.bodyMedium),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: () {},
                            child: Text(l10n.actionTake),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {},
                            child: Text(l10n.actionSkip),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Dört doz durumu etiketi.
            Text('Doz durumları', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                StatusChip(
                  label: l10n.doseStatusTaken,
                  icon: Icons.check,
                  colors: status.taken,
                ),
                StatusChip(
                  label: l10n.doseStatusSkipped,
                  icon: Icons.skip_next,
                  colors: status.skipped,
                ),
                StatusChip(
                  label: l10n.doseStatusMissed,
                  icon: Icons.error_outline,
                  colors: status.missed,
                ),
                StatusChip(
                  label: l10n.doseStatusPending,
                  icon: Icons.schedule,
                  colors: status.pending,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Metin alanı.
            const TextField(
              decoration: InputDecoration(labelText: 'İlaç adı'),
            ),
          ],
        ),
      ),
    );
  }
}