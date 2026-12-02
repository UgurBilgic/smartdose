/// main.dart
///
/// Uygulamanın giriş noktasıdır.
/// Flutter motorunu hazırlar, Firebase'i başlatır, gerçek repository'leri ve
/// bildirim servisini kurar ve kök widget olan [SmartDoseApp]'i çalıştırır.
library;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'repositories/asset_drug_catalog_repository.dart';
import 'repositories/auth_repository_impl.dart';
import 'repositories/firestore_care_link_repository.dart';
import 'repositories/firestore_dose_log_repository.dart';
import 'repositories/firestore_medication_repository.dart';
import 'repositories/firestore_schedule_repository.dart';
import 'repositories/firestore_user_repository.dart';
import 'services/auth_service.dart';
import 'services/local_notification_service.dart';

Future<void> main() async {
  // Firebase gibi platform kanallarını kullanmadan önce motorun
  // hazır olması gerekir.
  WidgetsFlutterBinding.ensureInitialized();

  // FlutterFire CLI'nin ürettiği platform ayarlarıyla Firebase başlatılır.
  // Başlatma tamamlanmadan arayüz çalıştırılmaz.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    SmartDoseApp(
      authRepository: AuthRepositoryImpl(AuthService()),
      userRepository: FirestoreUserRepository(),
      medicationRepository: FirestoreMedicationRepository(),
      scheduleRepository: FirestoreScheduleRepository(),
      doseLogRepository: FirestoreDoseLogRepository(),
      careLinkRepository: FirestoreCareLinkRepository(),
      drugCatalogRepository: AssetDrugCatalogRepository(),
      notificationService: LocalNotificationService(),
    ),
  );
}