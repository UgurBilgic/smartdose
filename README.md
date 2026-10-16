# SmartDose

İlaç kutusundaki ITS karekodunu okuyarak ilaç bilgilerini otomatik dolduran,
doz planı ve hatırlatma sunan Flutter tabanlı ilaç takip uygulaması.
Bitirme projesi olarak geliştirilmektedir.

> **Durum:** Geliştirme sürüyor. Kimlik doğrulama ve rol seçimi tamamlandı;
> karekod tarama, doz planı ve bildirimler sonraki fazlarda eklenecek.

## Özellikler

| Özellik                                    | Durum              |
| ------------------------------------------ | ------------------ |
| E-posta/şifre ile kayıt ve giriş           | Hazır              |
| Rol seçimi (hasta / bakıcı)                | Hazır              |
| Karekod (GS1 DataMatrix) ile ilaç ekleme   | Planlandı (Faz 4)  |
| Elle ilaç ekleme, doz planı                | Planlandı          |
| Hatırlatma bildirimi, "aldım / atladım"    | Planlandı (Faz 6)  |
| Haftalık uyum istatistiği, SKT uyarısı     | Planlandı          |
| Çevrimdışı destek                          | Planlandı (Faz 5)  |
| Bakıcı bağlantısı ve atlanan doz bildirimi | Planlandı (2. tur) |
| İlaç etkileşim kontrolü (RxNav)            | Planlandı (2. tur) |

## Teknoloji

- Flutter 3.47 (Material 3, açık/koyu tema), Dart
- Firebase: Authentication (e-posta/şifre), Cloud Firestore
- Durum yönetimi: Provider + ChangeNotifier (MVVM benzeri)
- Yerelleştirme: `flutter_localizations`, `.arb` (Türkçe)

## Mimari

Katmanlar tek yönlüdür: **View → ViewModel → Repository → Service**.
Repository'ler önce soyut sınıf olarak tanımlanır; testlerde elle yazılmış
fake sınıflar takılır (mock paketi kullanılmaz). Rota kararını durum tabanlı
`AuthGate` verir. Ayrıntılı diyagramlar: [docs/architecture.md](docs/architecture.md).

```
lib/
├── core/        tema, hata türleri, yardımcılar (doğrulayıcılar, dönüştürücüler)
├── l10n/        .arb metinleri ve üretilmiş yerelleştirme sınıfları
├── models/      değişmez veri sınıfları ve enum'lar
├── services/    dış sistem sarmalayıcıları (FirebaseAuth)
├── repositories/ soyut sözleşmeler ve Firebase uygulamaları
├── viewmodels/  ekran durumu ve iş mantığı
└── views/       ekranlar ve ortak widget'lar
```

## Veri modeli (Firestore)

```
users/{uid}                 displayName, email, role, fcmToken, createdAt
├── medications/{id}
├── schedules/{id}
└── doseLogs/{id}
links/{linkId}              (2. tur: bakıcı bağlantısı)
```

Güvenlik kuralları `firestore.rules` dosyasındadır: kullanıcı yalnızca kendi
belgelerine erişir; rol yalnızca bir kez atanabilir; tanımsız her yol reddedilir.

## Kurulum

Gereksinimler: Flutter 3.47 (stable), Android cihaz ya da emülatör, Firebase
projesi.

```bash
git clone https://github.com/UgurBilgic/smartdose.git
cd smartdose
flutter pub get
flutter gen-l10n
flutter run
```

Firebase yapılandırması (`google-services.json`, `firebase_options.dart`)
depoda bulunur. Kendi Firebase projenle çalıştırmak için `flutterfire configure`
komutunu çalıştır ve kuralları yayınla:

```bash
firebase deploy --only firestore:rules
```

## Test

```bash
flutter analyze
flutter test
```

Testler `lib/` yapısını aynalar. Firebase başlatılmaz; `AuthService`,
`AuthRepository` ve `UserRepository` yerine elle yazılmış fake sınıflar
kullanılır.

## Commit kuralları

`feat:`, `fix:`, `chore:`, `test:`, `docs:`, `refactor:` önekleri kullanılır.
