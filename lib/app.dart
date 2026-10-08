// lib/app.dart
//
// Uygulamanın kök widget'ı.
//
// MaterialApp burada yapılandırılır: tema (açık/koyu), tema modu ve ilk
// ekran. Rota tanımları (Faz 2'nin devamı) ve Provider kayıtları
// (ViewModel'ler geldikçe) de ileride bu dosyaya eklenecek.

import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'views/common/theme_preview_screen.dart';

/// SmartDose uygulamasının kök widget'ı.
class SmartDoseApp extends StatelessWidget {
  const SmartDoseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartDose',

      // Sağ üst köşedeki "DEBUG" bandını kapatır.
      debugShowCheckedModeBanner: false,

      // Açık ve koyu tema; hangisinin kullanılacağını telefonun
      // sistem ayarı belirler.
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,

      // Geçici: temayı doğrulamak için önizleme ekranı. Gerçek ilk ekran
      // (açılış / giriş) geldiğinde değiştirilecek.
      home: const ThemePreviewScreen(),
    );
  }
}