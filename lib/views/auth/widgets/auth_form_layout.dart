// lib/views/auth/widgets/auth_form_layout.dart
//
// Giriş ve kayıt ekranlarının ortak yerleşimi.
//
// Başlık, açıklama, isteğe bağlı hata kutusu, form alanları ve alt bağlantıyı
// tek düzende dizer. İçerik SafeArea içindedir, durum çubuğunun altına
// taşmaz; kaydırılabilir olduğu için klavye açıldığında ya da küçük
// ekranlarda taşma olmaz ve geniş ekranlarda en fazla 480 dp genişliğinde
// ortalanır.
//
// Bu widget metin üretmez: başlık, açıklama, hata ve bağlantı dışarıdan
// hazır verilir. Hata yalnızca renkle değil, ikon ve yazıyla da gösterilir;
// başlık ekran okuyucuya başlık olarak, hata kutusu ise görünür olduğunda
// okunacak canlı bölge olarak bildirilir.

import 'package:flutter/material.dart';

/// Başlık, açıklama, hata kutusu ve form alanlarını dizen ekran iskeleti.
class AuthFormLayout extends StatelessWidget {
  const AuthFormLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.errorMessage,
    this.footer,
  });

  /// Ekranın başlığı.
  final String title;

  /// Başlığın altındaki kısa açıklama.
  final String subtitle;

  /// Form alanları ve butonlar (yukarıdan aşağıya sırayla).
  final List<Widget> children;

  /// Gösterilecek hata metni; null ise hata kutusu çizilmez.
  final String? errorMessage;

  /// Formun altındaki bağlantı ya da yönlendirme; yoksa null.
  final Widget? footer;

  /// İçeriğin en geniş hali; geniş ekranlarda form çok yayılmasın diye.
  static const double _maxContentWidth = 480;

  /// Ekran kenarı boşluğu (4/8 ölçeği).
  static const double _pagePadding = 24;

  /// Bölümler arası boşluk (4/8 ölçeği).
  static const double _sectionGap = 16;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      // SafeArea: içerik saat/pil çubuğunun altına taşmaz.
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(_pagePadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxContentWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: theme.textTheme.headlineMedium),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: _pagePadding),
                  if (errorMessage case final message?) ...[
                    _ErrorBanner(message: message),
                    const SizedBox(height: _sectionGap),
                  ],
                  ...children,
                  if (footer case final footerWidget?) ...[
                    const SizedBox(height: _sectionGap),
                    footerWidget,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// İkon ve yazıyla gösterilen hata kutusu; ekran okuyucuya canlı bölge olarak
/// bildirilir.
class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: colors.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}