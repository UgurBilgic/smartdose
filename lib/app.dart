// lib/app.dart
//
// Uygulamanın kök widget'ı.
//
// MaterialApp burada yapılandırılır: tema (açık/koyu), tema modu,
// yerelleştirme (Türkçe) ve ilk ekran (AuthGate). AuthViewModel ve
// repository'ler burada Provider ile sağlanır; repository'ler ve bildirim
// servisi dışarıdan verilir, böylece gerçek uygulama Firebase'li ve yerel
// bildirimli uygulamaları, testler ise fake'leri takabilir.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'repositories/auth_repository.dart';
import 'repositories/care_link_repository.dart';
import 'repositories/dose_log_repository.dart';
import 'repositories/drug_catalog_repository.dart';
import 'repositories/medication_repository.dart';
import 'repositories/schedule_repository.dart';
import 'repositories/user_repository.dart';
import 'services/notification_service.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'views/auth/auth_gate.dart';

/// SmartDose uygulamasının kök widget'ı.
class SmartDoseApp extends StatelessWidget {
  const SmartDoseApp({
    super.key,
    required this.authRepository,
    required this.userRepository,
    required this.medicationRepository,
    required this.scheduleRepository,
    required this.doseLogRepository,
    required this.careLinkRepository,
    required this.drugCatalogRepository,
    this.notificationService,
  });

  /// Kayıt, giriş ve çıkış işlemleri için kullanılacak repository.
  final AuthRepository authRepository;

  /// Kullanıcı profili işlemleri için kullanılacak repository.
  final UserRepository userRepository;

  /// İlaç kayıtları için kullanılacak repository.
  final MedicationRepository medicationRepository;

  /// Doz planları için kullanılacak repository.
  final ScheduleRepository scheduleRepository;

  /// Doz kayıtları için kullanılacak repository.
  final DoseLogRepository doseLogRepository;

  /// Bakıcı davetleri ve hasta-bakıcı bağlantıları için repository.
  final CareLinkRepository careLinkRepository;

  /// Karekoddaki GTIN'den ilaç adı bulan katalog.
  final DrugCatalogRepository drugCatalogRepository;

  /// Doz hatırlatma bildirimleri; null ise bildirim planlanmaz.
  final NotificationService? notificationService;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<MedicationRepository>.value(value: medicationRepository),
        Provider<ScheduleRepository>.value(value: scheduleRepository),
        Provider<DoseLogRepository>.value(value: doseLogRepository),
        Provider<CareLinkRepository>.value(value: careLinkRepository),
        Provider<DrugCatalogRepository>.value(value: drugCatalogRepository),
        ChangeNotifierProvider<AuthViewModel>(
          // Oturum olaylarını uygulama açılır açılmaz dinlemeye başlasın.
          lazy: false,
          create: (_) => AuthViewModel(
            authRepository: authRepository,
            userRepository: userRepository,
          ),
        ),
      ],
      child: MaterialApp(
        // Başlık, yerelleştirme dosyasından okunur (görev yöneticisinde görünür).
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,

        // Sağ üst köşedeki "DEBUG" bandını kapatır.
        debugShowCheckedModeBanner: false,

        // Açık ve koyu tema; hangisinin kullanılacağını telefonun
        // sistem ayarı belirler.
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,

        // Yerelleştirme: metinler, tarih biçimleri ve sistem bileşenleri
        // (saat seçici vb.) .arb dosyalarındaki dillere göre çalışır.
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,

        // Kök ekranı oturum durumuna göre AuthGate seçer.
        home: AuthGate(notificationService: notificationService),
      ),
    );
  }
}