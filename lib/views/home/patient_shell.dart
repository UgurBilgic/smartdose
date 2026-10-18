// lib/views/home/patient_shell.dart
//
// Hasta kabuğu: alt gezinme çubuğu ve üç sekme.
//
//  - Bugün: şimdilik HomePlaceholderScreen (doz listesi sonraki fazda).
//  - İlaçlarım: MedicationListScreen.
//  - İstatistik: şimdilik StatsPlaceholderScreen.
//
// Sekmeler IndexedStack içinde tutulur; sekme değiştirince her sekmenin
// durumu (liste, kaydırma konumu) korunur ve ilaç akışı yeniden açılmaz.
// Her sekme kendi Scaffold ve AppBar'ına sahiptir.
//
// [scannerBuilder] ve [now] testlerde kamera ve saat yerine sahte değer
// takmak içindir.

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../repositories/medication_repository.dart';
import '../medications/medication_list_screen.dart';
import '../scan/scan_screen.dart';
import '../stats/stats_placeholder_screen.dart';
import 'home_placeholder_screen.dart';

/// Rolü hasta olan kullanıcının ana kabuğu.
class PatientShell extends StatefulWidget {
  const PatientShell({
    super.key,
    required this.repository,
    required this.uid,
    this.scannerBuilder,
    this.now,
  });

  /// İlaçların okunduğu ve yazıldığı repository.
  final MedicationRepository repository;

  /// Kullanıcının kimliği.
  final String uid;

  /// Tarama ekranındaki kamera görüntüsü; verilmezse gerçek kamera kullanılır.
  final ScannerBuilder? scannerBuilder;

  /// Şimdiki zamanı üretir; verilmezse sistem saati kullanılır.
  final DateTime Function()? now;

  @override
  State<PatientShell> createState() => _PatientShellState();
}

class _PatientShellState extends State<PatientShell> {
  /// Seçili sekme; "Bugün" ile başlar.
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const HomePlaceholderScreen(),
          MedicationListScreen(
            repository: widget.repository,
            uid: widget.uid,
            scannerBuilder: widget.scannerBuilder,
            now: widget.now,
          ),
          const StatsPlaceholderScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.today_outlined),
            selectedIcon: const Icon(Icons.today),
            label: l10n.today,
          ),
          NavigationDestination(
            icon: const Icon(Icons.medication_outlined),
            selectedIcon: const Icon(Icons.medication),
            label: l10n.medicationsTitle,
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart_outlined),
            selectedIcon: const Icon(Icons.bar_chart),
            label: l10n.statistics,
          ),
        ],
      ),
    );
  }
}