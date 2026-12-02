# SmartDose

İlaç kutusundaki ITS karekodunu okuyarak ilaç bilgilerini otomatik dolduran,
doz planı ve hatırlatma sunan Flutter tabanlı ilaç takip uygulaması.
Bitirme projesi olarak geliştirilmektedir.

> **Durum:** 1. tur (hasta tarafı) tamamlandı. Bakıcı bağlantısı, atlanan doz
> bildirimi ve ilaç etkileşim kontrolü 2. turda eklenecek.

## Özellikler

| Özellik                                    | Durum              |
| ------------------------------------------ | ------------------ |
| E-posta/şifre ile kayıt ve giriş           | Hazır              |
| Rol seçimi (hasta / bakıcı)                | Hazır              |
| Karekod (GS1 DataMatrix) ile ilaç ekleme   | Hazır              |
| Elle ilaç ekleme, doz planı                | Hazır              |
| Hatırlatma bildirimi, "aldım / atladım"    | Hazır              |
| Haftalık uyum istatistiği, SKT uyarısı     | Hazır              |
| Çevrimdışı destek (Firestore önbelleği)    | Hazır              |
| Bakıcı davet kodu ve canlı izleme          | Hazır              |
| Atlanan dozda bakıcıya anlık bildirim      | Kapsam dışı (*)    |
| İlaç etkileşim kontrolü (yerel katalog)    | Hazır              |

(*) Uygulama kapalıyken bildirim göndermek sunucu tarafı kod (Cloud Functions)
ve ücretli Firebase planı gerektirir. Bunun yerine bakıcı, hastanın kaçırılan
dozlarını uygulamada canlı ve kırmızı olarak görür.

## Bakıcı bağlantısı

Hasta, Bugün ekranındaki "Bakıcı davet et" düğmesiyle 24 saat geçerli, 6
haneli bir kod üretir (`invites/{kod}`). Bakıcı "Hasta ekle" ile kodu girer;
uygulama davetin varlığını ve süresini denetleyip `links/{hasta_bakıcı}`
bağlantısını yazar. Güvenlik kuralları bağlantıyı yalnızca geçerli bir davetle
kabul eder ve bakıcıya hastanın ilaç, plan ve doz kayıtları için **yalnızca
okuma** izni verir.

## Karekoddan ilaç adı

ITS karekodu ilaç adını taşımaz. GTIN'in başındaki 0 atılınca kutudaki 13
haneli barkod elde edilir; ad ve etken madde, TİTCK'nın "Ruhsatlı Beşeri
Tıbbi Ürünler Listesi"nden üretilen ve uygulamayla gelen katalogda aranır
(`assets/data/drug_catalog.json`, 27.11.2026 listesi, 23.105 ürün).
Katalogu güncellemek için yeni listeyi indirip:

```bash
python tools/build_drug_catalog.py <liste.xlsx> --date YYYY-MM-DD
```

## İlaç etkileşimleri

RxNav'ın (NLM) etkileşim API'si 2 Ocak 2024'te kapatıldığı için uygulamayla
birlikte gelen küçük, çevrimdışı bir katalog kullanılır
(`lib/core/data/interaction_catalog.dart`, 30 etken madde çifti). İlaçların
etken madde alanı ve adı Türkçe karakterlerden bağımsız olarak taranır;
olası etkileşimler İlaçlarım ekranının üstünde gösterilir. Liste eksiksiz
değildir ve tıbbi tavsiye yerine geçmez.

## Teknoloji

- Flutter 3.47 (Material 3, açık/koyu tema), Dart
- Firebase: Authentication (e-posta/şifre), Cloud Firestore (offline persistence)
- Karekod: `mobile_scanner` + kendi GS1 ayrıştırıcımız (`Gs1Parser`)
- Bildirim: `flutter_local_notifications` + `timezone`
- Durum yönetimi: Provider + ChangeNotifier (MVVM benzeri)
- Yerelleştirme: `flutter_localizations`, `.arb` (Türkçe)

## Mimari

Katmanlar tek yönlüdür: **View → ViewModel → Repository → Service**.
Repository'ler önce soyut sınıf olarak tanımlanır; testlerde elle yazılmış
fake sınıflar takılır (mock paketi kullanılmaz). Rota kararını durum tabanlı
`AuthGate` verir. Ayrıntılı diyagramlar: [docs/architecture.md](docs/architecture.md).

```
lib/
├── core/        tema, hata türleri, yardımcılar (GS1 ayrıştırıcı, doz ve
│                hatırlatma hesaplayıcıları, doğrulayıcılar, dönüştürücüler)
├── l10n/        .arb metinleri ve üretilmiş yerelleştirme sınıfları
├── models/      değişmez veri sınıfları ve enum'lar
├── services/    dış sistem sarmalayıcıları (FirebaseAuth, yerel bildirim)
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
invites/{code}              patientUid, patientName, createdAt, expiresAt
links/{patientUid_caregiverUid}  patientUid, caregiverUid, patientName, inviteCode, createdAt
```

Doz kayıtlarında yalnızca "alındı" ve "atlandı" saklanır; "bekliyor" ve
"kaçırıldı" (doz anından 2 saat sonra kayıt yoksa) arayüzde hesaplanır. Aynı
doz için tek kayıt vardır: belge kimliği `scheduleId_scheduledAtMs`. İlaç
silinince ona bağlı doz planları da silinir.

## Hatırlatmalar

Önümüzdeki 7 günün bekleyen dozları için tek seferlik yerel bildirimler
planlanır. Plan, ilaç ya da bugünün kayıtları değişince hepsi yeniden
hesaplanır; alınan/atlanan doz için bildirim kalmaz, çıkışta tüm bildirimler
silinir. Tam zamanlı alarm izni yoksa yaklaşık zamanlı alarma düşülür.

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
flutter run --release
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

Firestore güvenlik kuralları emülatörde ayrıca test edilir (Node 20+, Java 21+
ve Firebase CLI gerekir):

```bash
cd firestore_tests
npm install
npm test
```

Testler `lib/` yapısını aynalar. Firebase başlatılmaz; repository'ler ve
bildirim servisi yerine elle yazılmış fake sınıflar kullanılır (ortak olanlar
`test/helpers/` altında). Saat dışarıdan verildiği için zamana bağlı
davranışlar (kaçırılan doz, hatırlatma zamanı) sabit tarihlerle test edilir.

## Commit kuralları

`feat:`, `fix:`, `chore:`, `test:`, `docs:`, `refactor:` önekleri kullanılır.
