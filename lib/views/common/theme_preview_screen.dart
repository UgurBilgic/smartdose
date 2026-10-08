// lib/views/common/theme_preview_screen.dart
//
// GEÇİCİ ekran: Tasarım sisteminin telefonda doğru göründüğünü kontrol etmek
// için kullanılır. Başlıkları, butonları, kartı, metin alanını ve dört doz
// durumu etiketini gösterir. Temayı doğruladıktan sonra silinecek.
//
// Üst çubuk (saat/pil alanı) çakışmasını AppBar kendisi yönetir; gövde ise
// SafeArea içinde olduğu için alt gezinme çubuğuna da taşmaz.

import 'package:flutter/material.dart';

import '../../core/theme/status_colors.dart';

/// Tema önizleme ekranı (geçici).
class ThemePreviewScreen extends StatelessWidget {
  const ThemePreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final status = StatusColors.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Tema önizleme')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Bugün', style: textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text('Gövde yazısı en az 16 sp okunur.', style: textTheme.bodyMedium),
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
                            child: const Text('Aldım'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {},
                            child: const Text('Atla'),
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
                _StatusChip(
                  label: 'Alındı',
                  icon: Icons.check,
                  colors: status.taken,
                ),
                _StatusChip(
                  label: 'Atlandı',
                  icon: Icons.skip_next,
                  colors: status.skipped,
                ),
                _StatusChip(
                  label: 'Kaçırıldı',
                  icon: Icons.error_outline,
                  colors: status.missed,
                ),
                _StatusChip(
                  label: 'Bekliyor',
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

/// Renk + ikon + yazı ile durum gösteren etiket.
/// Durum yalnızca renge bağlı değildir (renk körlüğüne uygun).
class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.icon,
    required this.colors,
  });

  final String label;
  final IconData icon;
  final StatusColorPair colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: colors.foreground),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: colors.foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}