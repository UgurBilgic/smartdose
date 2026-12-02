import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('tr')];

  /// Uygulamanın adı. Görev yöneticisinde ve sistem ekranlarında görünür.
  ///
  /// In tr, this message translates to:
  /// **'SmartDose'**
  String get appTitle;

  /// Günün dozlarını gösteren ana sekmenin başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Bugün'**
  String get today;

  /// Doz zamanında alındığında gösterilen durum etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Alındı'**
  String get doseStatusTaken;

  /// Kullanıcı dozu bilinçli olarak atladığında gösterilen durum etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Atlandı'**
  String get doseStatusSkipped;

  /// Doz saati geçip işlem yapılmadığında gösterilen durum etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Kaçırıldı'**
  String get doseStatusMissed;

  /// Doz saati henüz gelmediğinde gösterilen durum etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Bekliyor'**
  String get doseStatusPending;

  /// Dozu aldığını işaretleyen butonun yazısı.
  ///
  /// In tr, this message translates to:
  /// **'Aldım'**
  String get actionTake;

  /// Dozu atlamayı işaretleyen butonun yazısı.
  ///
  /// In tr, this message translates to:
  /// **'Atla'**
  String get actionSkip;

  /// Yükleme göstergesinin ekran okuyucu etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Yükleniyor'**
  String get loading;

  /// Oturumu kapatan butonun yazısı.
  ///
  /// In tr, this message translates to:
  /// **'Çıkış yap'**
  String get signOut;

  /// Başarısız bir işlemi yeniden deneyen butonun yazısı.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar dene'**
  String get retry;

  /// Bir iletişim kutusunu işlem yapmadan kapatan butonun yazısı.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get cancel;

  /// E-posta alanının etiketi (giriş ve kayıt formları).
  ///
  /// In tr, this message translates to:
  /// **'E-posta'**
  String get emailLabel;

  /// Şifre alanının etiketi (giriş ve kayıt formları).
  ///
  /// In tr, this message translates to:
  /// **'Şifre'**
  String get passwordLabel;

  /// Kayıt formundaki şifre tekrarı alanının etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Şifre tekrarı'**
  String get confirmPasswordLabel;

  /// Kayıt formundaki görünen ad alanının etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Ad soyad'**
  String get displayNameLabel;

  /// Şifre alanındaki düğmenin ipucu ve ekran okuyucu etiketi. Şifre gizliyken görünür.
  ///
  /// In tr, this message translates to:
  /// **'Şifreyi göster'**
  String get showPassword;

  /// Şifre alanındaki düğmenin ipucu ve ekran okuyucu etiketi. Şifre görünürken gösterilir.
  ///
  /// In tr, this message translates to:
  /// **'Şifreyi gizle'**
  String get hidePassword;

  /// Giriş ekranının başlığı ve giriş butonunun yazısı.
  ///
  /// In tr, this message translates to:
  /// **'Giriş yap'**
  String get loginTitle;

  /// Giriş ekranında başlığın altındaki kısa açıklama.
  ///
  /// In tr, this message translates to:
  /// **'İlaçlarını takip etmeye devam etmek için hesabına giriş yap.'**
  String get loginSubtitle;

  /// Giriş ekranından kayıt ekranına geçiren bağlantının yazısı.
  ///
  /// In tr, this message translates to:
  /// **'Hesabın yok mu? Kayıt ol'**
  String get goToRegister;

  /// Kayıt ekranının başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Hesap oluştur'**
  String get registerTitle;

  /// Kayıt ekranında başlığın altındaki kısa açıklama.
  ///
  /// In tr, this message translates to:
  /// **'SmartDose\'u kullanmaya başlamak için hesabını oluştur.'**
  String get registerSubtitle;

  /// Kayıt formunu gönderen butonun yazısı.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt ol'**
  String get registerButton;

  /// Kayıt ekranından giriş ekranına geçiren bağlantının yazısı.
  ///
  /// In tr, this message translates to:
  /// **'Zaten hesabın var mı? Giriş yap'**
  String get goToLogin;

  /// Rol seçim ekranının başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Rolünü seç'**
  String get roleSelectionTitle;

  /// Rol seçim ekranında başlığın altındaki açıklama.
  ///
  /// In tr, this message translates to:
  /// **'SmartDose\'u nasıl kullanacağını seç. Bu seçim hesabında saklanır ve şimdilik sonradan değiştirilemez.'**
  String get roleSelectionSubtitle;

  /// Kendi ilaçlarını takip eden kullanıcı rolünün adı.
  ///
  /// In tr, this message translates to:
  /// **'Hasta'**
  String get rolePatient;

  /// Hasta rolü kartındaki açıklama.
  ///
  /// In tr, this message translates to:
  /// **'İlaçlarımı takip etmek ve dozlarımı hatırlamak istiyorum.'**
  String get rolePatientDescription;

  /// Bir hastanın dozlarını izleyen kullanıcı rolünün adı.
  ///
  /// In tr, this message translates to:
  /// **'Bakıcı'**
  String get roleCaregiver;

  /// Bakıcı rolü kartındaki açıklama.
  ///
  /// In tr, this message translates to:
  /// **'Yakınımın ilaç kullanımını izlemek istiyorum.'**
  String get roleCaregiverDescription;

  /// Oturum açık ama profil okunamadığında gösterilen ekranın başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Profilin yüklenemedi'**
  String get profileUnavailableTitle;

  /// Profil yüklenemediğinde gösterilen açıklama.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantını kontrol edip tekrar dene.'**
  String get profileUnavailableMessage;

  /// Ana ekran yer tutucusundaki karşılama metni.
  ///
  /// In tr, this message translates to:
  /// **'Merhaba, {name}'**
  String homeGreeting(String name);

  /// Hasta ana ekranı geçici olarak boşken gösterilen açıklama.
  ///
  /// In tr, this message translates to:
  /// **'Bugünkü dozların burada görünecek.'**
  String get homePatientPlaceholder;

  /// Bakıcı ana ekranı geçici olarak boşken gösterilen açıklama.
  ///
  /// In tr, this message translates to:
  /// **'Hastanı davet koduyla bağlayıp dozlarını izleme özelliği yakında eklenecek.'**
  String get homeCaregiverPlaceholder;

  /// Karekod tarama ekranının başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Karekodu tara'**
  String get scanTitle;

  /// Tarama ekranında kamera görüntüsünün üstündeki yönlendirme metni.
  ///
  /// In tr, this message translates to:
  /// **'Karekodu çerçevenin içine getir.'**
  String get scanInstruction;

  /// Okunan kod ITS karekodu olarak çözülemediğinde gösterilen uyarı.
  ///
  /// In tr, this message translates to:
  /// **'Bu bir ilaç karekodu değil. Başka bir kod dene.'**
  String get scanInvalid;

  /// Kamera izni verilmediğinde ya da kamera kullanılamadığında gösterilen açıklama.
  ///
  /// In tr, this message translates to:
  /// **'Kamera açılamadı. Kamera iznini kontrol edip tekrar dene.'**
  String get scanCameraUnavailable;

  /// İlaç ekleme/onay ekranının başlığı.
  ///
  /// In tr, this message translates to:
  /// **'İlaç bilgileri'**
  String get medicationFormTitle;

  /// İlaç adı alanının etiketi.
  ///
  /// In tr, this message translates to:
  /// **'İlaç adı'**
  String get medicationNameLabel;

  /// Etken madde alanının etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Etken madde (isteğe bağlı)'**
  String get activeIngredientLabel;

  /// Son kullanma tarihi alanının etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Son kullanma tarihi'**
  String get expiryDateLabel;

  /// Karekoddan okunan bilgilerin gösterildiği kartın başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Karekoddan okunanlar'**
  String get scannedInfoTitle;

  /// Ürün barkod numarasının (GTIN) etiketi.
  ///
  /// In tr, this message translates to:
  /// **'GTIN'**
  String get gtinLabel;

  /// Kutu seri numarasının etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Seri no'**
  String get serialNumberLabel;

  /// Kutu parti numarasının etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Parti no'**
  String get batchNumberLabel;

  /// İlaç formunu kaydeden butonun yazısı.
  ///
  /// In tr, this message translates to:
  /// **'Kaydet'**
  String get saveMedication;

  /// İlaç kaydı başarısız olduğunda gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'İlaç kaydedilemedi. Tekrar dene.'**
  String get medicationSaveFailed;

  /// İlaç listesi ekranının başlığı ve alt gezinme sekmesinin adı.
  ///
  /// In tr, this message translates to:
  /// **'İlaçlarım'**
  String get medicationsTitle;

  /// İlaç listesi boşken gösterilen başlık.
  ///
  /// In tr, this message translates to:
  /// **'Henüz ilaç eklemedin.'**
  String get medicationsEmpty;

  /// İlaç listesi boşken gösterilen yönlendirme.
  ///
  /// In tr, this message translates to:
  /// **'Karekodla ya da elle ekleyerek başla.'**
  String get medicationsEmptyHint;

  /// İlaç listesi okunamadığında gösterilen açıklama.
  ///
  /// In tr, this message translates to:
  /// **'İlaçların yüklenemedi. Bağlantını kontrol edip tekrar dene.'**
  String get medicationsLoadFailed;

  /// İlacı karekod tarayarak eklemeyi başlatan butonun yazısı.
  ///
  /// In tr, this message translates to:
  /// **'Karekodla ekle'**
  String get addByScan;

  /// İlacı elle eklemeyi başlatan düğmenin ipucu ve ekran okuyucu etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Elle ekle'**
  String get addManually;

  /// İlaç kartındaki son kullanma tarihi satırı.
  ///
  /// In tr, this message translates to:
  /// **'SKT: {date}'**
  String expiryLabel(String date);

  /// Son kullanma tarihi geçmiş ilaçlarda gösterilen durum etiketi.
  ///
  /// In tr, this message translates to:
  /// **'SKT geçti'**
  String get expiryExpired;

  /// Son kullanma tarihine 30 gün ya da daha az kalan ilaçlarda gösterilen durum etiketi.
  ///
  /// In tr, this message translates to:
  /// **'SKT yaklaşıyor'**
  String get expiryExpiringSoon;

  /// İlacı silen düğmenin ipucu ve onay butonunun yazısı.
  ///
  /// In tr, this message translates to:
  /// **'Sil'**
  String get deleteMedication;

  /// İlaç silme onay penceresinin başlığı.
  ///
  /// In tr, this message translates to:
  /// **'İlacı sil?'**
  String get deleteMedicationTitle;

  /// İlaç silme onay penceresinin açıklaması.
  ///
  /// In tr, this message translates to:
  /// **'{name} listeden silinecek.'**
  String deleteMedicationMessage(String name);

  /// İlaç silme başarısız olduğunda gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'İlaç silinemedi. Tekrar dene.'**
  String get medicationDeleteFailed;

  /// İstatistik ekranının başlığı ve alt gezinme sekmesinin adı.
  ///
  /// In tr, this message translates to:
  /// **'İstatistik'**
  String get statistics;

  /// Değerlendirilecek doz yokken istatistik ekranında gösterilen başlık.
  ///
  /// In tr, this message translates to:
  /// **'Haftalık uyum istatistiğin burada görünecek.'**
  String get statisticsPlaceholder;

  /// Değerlendirilecek doz yokken istatistik ekranındaki yönlendirme.
  ///
  /// In tr, this message translates to:
  /// **'Bir ilaca doz planı ekleyip dozlarını işaretlemeye başla.'**
  String get statsNoDataHint;

  /// İstatistik verisi okunamadığında gösterilen açıklama.
  ///
  /// In tr, this message translates to:
  /// **'İstatistiğin yüklenemedi. Bağlantını kontrol edip tekrar dene.'**
  String get statsLoadFailed;

  /// Son 7 günün uyum yüzdesini gösteren kartın başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Haftalık uyum'**
  String get statsWeeklyAdherence;

  /// Uyum yüzdesi, örneğin %85.
  ///
  /// In tr, this message translates to:
  /// **'%{percent}'**
  String statsAdherencePercent(int percent);

  /// Gün gün uyum listesinin başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Son 7 gün'**
  String get statsLast7Days;

  /// Bugün ekranının üstündeki ilerleme özeti.
  ///
  /// In tr, this message translates to:
  /// **'{taken}/{total} doz alındı'**
  String todayProgress(int taken, int total);

  /// Günün dozu olmadığında gösterilen başlık.
  ///
  /// In tr, this message translates to:
  /// **'Bugün için planlanmış dozun yok.'**
  String get todayEmpty;

  /// Günün dozu olmadığında gösterilen yönlendirme.
  ///
  /// In tr, this message translates to:
  /// **'İlaçlarım sekmesinden bir ilaca doz planı ekleyebilirsin.'**
  String get todayEmptyHint;

  /// Günün dozları okunamadığında gösterilen açıklama.
  ///
  /// In tr, this message translates to:
  /// **'Dozların yüklenemedi. Bağlantını kontrol edip tekrar dene.'**
  String get todayLoadFailed;

  /// Aldım ya da atla kaydı başarısız olduğunda gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'İşlem kaydedilemedi. Tekrar dene.'**
  String get doseActionFailed;

  /// İlaç kartındaki doz planı ekleme düğmesinin ipucu ve ekran okuyucu etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Doz planı ekle'**
  String get addSchedule;

  /// Doz planı ekranının başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Doz planı'**
  String get scheduleFormTitle;

  /// Doz saatleri bölümünün başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Doz saatleri'**
  String get scheduleTimesLabel;

  /// Yeni doz saati ekleyen butonun yazısı.
  ///
  /// In tr, this message translates to:
  /// **'Saat ekle'**
  String get addTime;

  /// Doz saatini kaldıran düğmenin ipucu ve ekran okuyucu etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Saati kaldır'**
  String get removeTime;

  /// Hafta günleri bölümünün başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Günler'**
  String get scheduleDaysLabel;

  /// Pazartesinin kısa adı.
  ///
  /// In tr, this message translates to:
  /// **'Pzt'**
  String get weekdayShortMon;

  /// Salının kısa adı.
  ///
  /// In tr, this message translates to:
  /// **'Sal'**
  String get weekdayShortTue;

  /// Çarşambanın kısa adı.
  ///
  /// In tr, this message translates to:
  /// **'Çar'**
  String get weekdayShortWed;

  /// Perşembenin kısa adı.
  ///
  /// In tr, this message translates to:
  /// **'Per'**
  String get weekdayShortThu;

  /// Cumanın kısa adı.
  ///
  /// In tr, this message translates to:
  /// **'Cum'**
  String get weekdayShortFri;

  /// Cumartesinin kısa adı.
  ///
  /// In tr, this message translates to:
  /// **'Cmt'**
  String get weekdayShortSat;

  /// Pazarın kısa adı.
  ///
  /// In tr, this message translates to:
  /// **'Paz'**
  String get weekdayShortSun;

  /// Plan başlangıç tarihi alanının etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Başlangıç tarihi'**
  String get scheduleStartDateLabel;

  /// Plan bitiş tarihi alanının etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Bitiş tarihi (isteğe bağlı)'**
  String get scheduleEndDateLabel;

  /// Bitiş tarihini kaldıran düğmenin ipucu ve ekran okuyucu etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Bitiş tarihini temizle'**
  String get clearEndDate;

  /// Doz notu alanının etiketi, örneğin tok karnına.
  ///
  /// In tr, this message translates to:
  /// **'Doz notu (isteğe bağlı)'**
  String get doseNoteLabel;

  /// Doz planı formunu kaydeden butonun yazısı.
  ///
  /// In tr, this message translates to:
  /// **'Planı kaydet'**
  String get saveSchedule;

  /// Plan kaydı başarısız olduğunda gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'Plan kaydedilemedi. Tekrar dene.'**
  String get scheduleSaveFailed;

  /// Hiç doz saati eklenmediğinde gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'En az bir doz saati ekle.'**
  String get scheduleTimesRequired;

  /// Aynı doz saati ikinci kez eklenmek istendiğinde gösterilen uyarı.
  ///
  /// In tr, this message translates to:
  /// **'Bu saat zaten ekli.'**
  String get scheduleTimeDuplicate;

  /// Hiç gün seçilmediğinde gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'En az bir gün seç.'**
  String get scheduleDaysRequired;

  /// Bitiş tarihi başlangıçtan önce seçildiğinde gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'Bitiş tarihi başlangıç tarihinden önce olamaz.'**
  String get scheduleEndBeforeStart;

  /// Android bildirim kanalının adı.
  ///
  /// In tr, this message translates to:
  /// **'Doz hatırlatmaları'**
  String get notificationChannelName;

  /// Android bildirim kanalının açıklaması.
  ///
  /// In tr, this message translates to:
  /// **'İlaç dozu zamanı geldiğinde hatırlatır.'**
  String get notificationChannelDescription;

  /// Doz hatırlatma bildiriminin başlığı.
  ///
  /// In tr, this message translates to:
  /// **'İlaç zamanı'**
  String get notificationTitle;

  /// Doz hatırlatma bildiriminin metni.
  ///
  /// In tr, this message translates to:
  /// **'{name} dozunu alma zamanı.'**
  String notificationBody(String name);

  /// Zorunlu bir form alanı boş bırakıldığında gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'Bu alan boş bırakılamaz.'**
  String get validationRequired;

  /// E-posta biçimi geçersiz olduğunda gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'Geçerli bir e-posta adresi gir.'**
  String get validationInvalidEmail;

  /// Şifre çok kısa olduğunda gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'Şifre en az {min} karakter olmalı.'**
  String validationPasswordTooShort(int min);

  /// Şifre tekrarı şifreyle aynı olmadığında gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'Şifreler uyuşmuyor.'**
  String get validationPasswordMismatch;

  /// Sunucu e-posta adresini geçersiz bulduğunda gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'E-posta adresi geçersiz.'**
  String get authErrorInvalidEmail;

  /// Giriş bilgileri yanlış olduğunda gösterilen hata. Hangisinin yanlış olduğu bilerek belirtilmez.
  ///
  /// In tr, this message translates to:
  /// **'E-posta veya şifre hatalı.'**
  String get authErrorWrongCredentials;

  /// Kayıtta e-posta başka bir hesapta kullanıldığında gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'Bu e-posta ile zaten bir hesap var.'**
  String get authErrorEmailInUse;

  /// Sunucu şifreyi zayıf bulduğunda gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'Şifre çok zayıf. Daha uzun ve karmaşık bir şifre dene.'**
  String get authErrorWeakPassword;

  /// Devre dışı bir hesapla giriş denendiğinde gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'Bu hesap devre dışı bırakılmış.'**
  String get authErrorUserDisabled;

  /// Sunucu çok fazla istek nedeniyle işlemi geçici olarak engellediğinde gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'Çok fazla deneme yapıldı. Biraz bekleyip tekrar dene.'**
  String get authErrorTooManyRequests;

  /// Ağ bağlantısı olmadığında gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı kurulamadı. İnternetini kontrol et.'**
  String get authErrorNetwork;

  /// Tanınmayan ya da beklenmeyen bir hata olduğunda gösterilen genel hata.
  ///
  /// In tr, this message translates to:
  /// **'Bir şeyler ters gitti. Lütfen tekrar dene.'**
  String get authErrorUnknown;

  /// İlaç listesinin üstünde, ilaçlar arasında etkileşim bulunduğunda gösterilen uyarı başlığı.
  ///
  /// In tr, this message translates to:
  /// **'{count, plural, =1{1 olası ilaç etkileşimi var} other{{count} olası ilaç etkileşimi var}}'**
  String interactionBannerTitle(int count);

  /// Etkileşim uyarısının altındaki ipucu.
  ///
  /// In tr, this message translates to:
  /// **'Ayrıntılar için dokun.'**
  String get interactionBannerHint;

  /// Etkileşim ayrıntılarını gösteren alt sayfanın başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Olası ilaç etkileşimleri'**
  String get interactionSheetTitle;

  /// Ciddi etkileşim etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Ciddi'**
  String get interactionSeverityMajor;

  /// Orta düzey etkileşim etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Orta'**
  String get interactionSeverityModerate;

  /// Etkileşen iki ilacın adını birlikte gösteren başlık.
  ///
  /// In tr, this message translates to:
  /// **'{first} + {second}'**
  String interactionPair(String first, String second);

  /// Etkileşim ayrıntılarının altındaki uyarı metni.
  ///
  /// In tr, this message translates to:
  /// **'Bu liste sınırlı bir örnek veri setine dayanır ve tıbbi tavsiye değildir. İlaçlarını değiştirmeden önce doktoruna ya da eczacına danış.'**
  String get interactionDisclaimer;

  /// Hastanın bakıcı davet kodu oluşturduğu düğme ve ekran başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Bakıcı davet et'**
  String get inviteCaregiver;

  /// Davet ekranındaki açıklama.
  ///
  /// In tr, this message translates to:
  /// **'Bu kodu bakıcına ver. Bakıcın uygulamada \"Hasta ekle\"ye dokunup kodu girince dozlarını görebilir.'**
  String get inviteInstructions;

  /// Davet kodunun etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Davet kodu'**
  String get inviteCodeLabel;

  /// Davet kodu alanının ipucu.
  ///
  /// In tr, this message translates to:
  /// **'6 haneli kod'**
  String get inviteCodeHint;

  /// Davet kodunun geçerlilik sonu.
  ///
  /// In tr, this message translates to:
  /// **'{dateTime} tarihine kadar geçerli.'**
  String inviteValidUntil(String dateTime);

  /// Yeni davet kodu üreten düğme.
  ///
  /// In tr, this message translates to:
  /// **'Yeni kod oluştur'**
  String get inviteNewCode;

  /// Davet kodu oluşturulamadığında gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'Davet kodu oluşturulamadı. İnternetini kontrol edip tekrar dene.'**
  String get inviteCreateFailed;

  /// Bakıcı ana ekranının başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Hastalarım'**
  String get caregiverHomeTitle;

  /// Bakıcının bağlı hastası yokken gösterilen mesaj.
  ///
  /// In tr, this message translates to:
  /// **'Henüz bağlı hastan yok.'**
  String get caregiverEmpty;

  /// Bakıcının boş listesindeki ipucu.
  ///
  /// In tr, this message translates to:
  /// **'Hastandan davet kodunu iste ve \"Hasta ekle\" ile gir.'**
  String get caregiverEmptyHint;

  /// Bakıcının hasta listesi okunamadığında gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'Hasta listesi yüklenemedi.'**
  String get caregiverLoadFailed;

  /// Bakıcının davet koduyla hasta eklediği düğme ve pencere başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Hasta ekle'**
  String get addPatient;

  /// Davet kodu penceresinin onay düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Bağlan'**
  String get linkAction;

  /// Hasta bağlantısı kurulunca gösterilen mesaj.
  ///
  /// In tr, this message translates to:
  /// **'{name} eklendi.'**
  String linkSuccess(String name);

  /// Davet kodu biçimi hatalıyken gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'Kod 6 rakamdan oluşmalı.'**
  String get linkErrorInvalidCode;

  /// Davet bulunamadığında gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'Bu kodla bir davet bulunamadı.'**
  String get linkErrorNotFound;

  /// Davetin süresi dolduğunda gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'Bu davetin süresi dolmuş. Hastandan yeni kod iste.'**
  String get linkErrorExpired;

  /// Ağ hatasında gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı kurulamadı. İnternetini kontrol et.'**
  String get linkErrorNetwork;

  /// Bilinmeyen bağlantı hatasında gösterilen hata.
  ///
  /// In tr, this message translates to:
  /// **'Hasta eklenemedi. Lütfen tekrar dene.'**
  String get linkErrorUnknown;

  /// Karekoddaki ilaç katalogda bulunup form doldurulduğunda gösterilen bilgi.
  ///
  /// In tr, this message translates to:
  /// **'Ad ve etken madde TİTCK ilaç listesinden dolduruldu. Kontrol et, gerekirse düzelt.'**
  String get catalogPrefilled;

  /// Karekoddaki ilaç katalogda bulunamadığında gösterilen bilgi.
  ///
  /// In tr, this message translates to:
  /// **'Bu ilaç listede bulunamadı; adını kutudan yazabilirsin.'**
  String get catalogNotFound;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
