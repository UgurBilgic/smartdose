// lib/main.dart
//
// Uygulamanın başlangıç noktası.
//
// Bu dosya bilinçli olarak sade tutulur: yalnızca Flutter altyapısını hazırlar
// ve kök widget'ı çalıştırır. Uygulamanın asıl yapılandırması app.dart
// dosyasındadır. Firebase gibi asenkron başlatmalar (Faz 3) buraya,
// runApp'ten önce eklenecek.

import 'package:flutter/material.dart';

import 'app.dart';

void main() {
  // Uygulama başlamadan önce yapılacak platform çağrıları için gereklidir.
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const SmartDoseApp());
}