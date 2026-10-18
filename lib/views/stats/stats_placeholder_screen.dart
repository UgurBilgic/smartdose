// lib/views/stats/stats_placeholder_screen.dart
//
// Geçici istatistik ekranı.
//
// Hasta kabuğundaki "İstatistik" sekmesinde gösterilir. Haftalık uyum
// istatistiği ilgili fazda yazıldığında bu ekranın yerini alacaktır.

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// İstatistik sekmesinin geçici içeriği.
class StatsPlaceholderScreen extends StatelessWidget {
  const StatsPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.statistics)),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.bar_chart_outlined,
                  size: 48,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.statisticsPlaceholder,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}