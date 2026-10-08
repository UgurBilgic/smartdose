/// main.dart
///
/// Uygulamanın giriş noktasıdır.
/// Flutter motorunu hazırlar, Firebase'i başlatır ve kök widget olan
/// [SmartDoseApp]'i çalıştırır.
library;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  // Firebase gibi platform kanallarını kullanmadan önce motorun
  // hazır olması gerekir.
  WidgetsFlutterBinding.ensureInitialized();

  // FlutterFire CLI'nin ürettiği platform ayarlarıyla Firebase başlatılır.
  // Başlatma tamamlanmadan arayüz çalıştırılmaz.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const SmartDoseApp());
}