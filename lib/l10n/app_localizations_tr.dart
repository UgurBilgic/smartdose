// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'SmartDose';

  @override
  String get today => 'Bugün';

  @override
  String get doseStatusTaken => 'Alındı';

  @override
  String get doseStatusSkipped => 'Atlandı';

  @override
  String get doseStatusMissed => 'Kaçırıldı';

  @override
  String get doseStatusPending => 'Bekliyor';

  @override
  String get actionTake => 'Aldım';

  @override
  String get actionSkip => 'Atla';

  @override
  String get loading => 'Yükleniyor';

  @override
  String get signOut => 'Çıkış yap';

  @override
  String get retry => 'Tekrar dene';

  @override
  String get cancel => 'Vazgeç';

  @override
  String get emailLabel => 'E-posta';

  @override
  String get passwordLabel => 'Şifre';

  @override
  String get confirmPasswordLabel => 'Şifre tekrarı';

  @override
  String get displayNameLabel => 'Ad soyad';

  @override
  String get showPassword => 'Şifreyi göster';

  @override
  String get hidePassword => 'Şifreyi gizle';

  @override
  String get loginTitle => 'Giriş yap';

  @override
  String get loginSubtitle =>
      'İlaçlarını takip etmeye devam etmek için hesabına giriş yap.';

  @override
  String get goToRegister => 'Hesabın yok mu? Kayıt ol';

  @override
  String get registerTitle => 'Hesap oluştur';

  @override
  String get registerSubtitle =>
      'SmartDose\'u kullanmaya başlamak için hesabını oluştur.';

  @override
  String get registerButton => 'Kayıt ol';

  @override
  String get goToLogin => 'Zaten hesabın var mı? Giriş yap';

  @override
  String get roleSelectionTitle => 'Rolünü seç';

  @override
  String get roleSelectionSubtitle =>
      'SmartDose\'u nasıl kullanacağını seç. Bu seçim hesabında saklanır ve şimdilik sonradan değiştirilemez.';

  @override
  String get rolePatient => 'Hasta';

  @override
  String get rolePatientDescription =>
      'İlaçlarımı takip etmek ve dozlarımı hatırlamak istiyorum.';

  @override
  String get roleCaregiver => 'Bakıcı';

  @override
  String get roleCaregiverDescription =>
      'Yakınımın ilaç kullanımını izlemek istiyorum.';

  @override
  String get profileUnavailableTitle => 'Profilin yüklenemedi';

  @override
  String get profileUnavailableMessage =>
      'Bağlantını kontrol edip tekrar dene.';

  @override
  String homeGreeting(String name) {
    return 'Merhaba, $name';
  }

  @override
  String get homePatientPlaceholder => 'Bugünkü dozların burada görünecek.';

  @override
  String get homeCaregiverPlaceholder =>
      'Hastanı davet koduyla bağlayıp dozlarını izleme özelliği yakında eklenecek.';

  @override
  String get scanTitle => 'Karekodu tara';

  @override
  String get scanInstruction => 'Karekodu çerçevenin içine getir.';

  @override
  String get scanInvalid => 'Bu bir ilaç karekodu değil. Başka bir kod dene.';

  @override
  String get scanCameraUnavailable =>
      'Kamera açılamadı. Kamera iznini kontrol edip tekrar dene.';

  @override
  String get medicationFormTitle => 'İlaç bilgileri';

  @override
  String get medicationNameLabel => 'İlaç adı';

  @override
  String get activeIngredientLabel => 'Etken madde (isteğe bağlı)';

  @override
  String get expiryDateLabel => 'Son kullanma tarihi';

  @override
  String get scannedInfoTitle => 'Karekoddan okunanlar';

  @override
  String get gtinLabel => 'GTIN';

  @override
  String get serialNumberLabel => 'Seri no';

  @override
  String get batchNumberLabel => 'Parti no';

  @override
  String get saveMedication => 'Kaydet';

  @override
  String get medicationSaveFailed => 'İlaç kaydedilemedi. Tekrar dene.';

  @override
  String get medicationsTitle => 'İlaçlarım';

  @override
  String get medicationsEmpty => 'Henüz ilaç eklemedin.';

  @override
  String get medicationsEmptyHint => 'Karekodla ya da elle ekleyerek başla.';

  @override
  String get medicationsLoadFailed =>
      'İlaçların yüklenemedi. Bağlantını kontrol edip tekrar dene.';

  @override
  String get addByScan => 'Karekodla ekle';

  @override
  String get addManually => 'Elle ekle';

  @override
  String expiryLabel(String date) {
    return 'SKT: $date';
  }

  @override
  String get expiryExpired => 'SKT geçti';

  @override
  String get expiryExpiringSoon => 'SKT yaklaşıyor';

  @override
  String get deleteMedication => 'Sil';

  @override
  String get deleteMedicationTitle => 'İlacı sil?';

  @override
  String deleteMedicationMessage(String name) {
    return '$name listeden silinecek.';
  }

  @override
  String get medicationDeleteFailed => 'İlaç silinemedi. Tekrar dene.';

  @override
  String get statistics => 'İstatistik';

  @override
  String get statisticsPlaceholder =>
      'Haftalık uyum istatistiğin burada görünecek.';

  @override
  String get statsNoDataHint =>
      'Bir ilaca doz planı ekleyip dozlarını işaretlemeye başla.';

  @override
  String get statsLoadFailed =>
      'İstatistiğin yüklenemedi. Bağlantını kontrol edip tekrar dene.';

  @override
  String get statsWeeklyAdherence => 'Haftalık uyum';

  @override
  String statsAdherencePercent(int percent) {
    return '%$percent';
  }

  @override
  String get statsLast7Days => 'Son 7 gün';

  @override
  String todayProgress(int taken, int total) {
    return '$taken/$total doz alındı';
  }

  @override
  String get todayEmpty => 'Bugün için planlanmış dozun yok.';

  @override
  String get todayEmptyHint =>
      'İlaçlarım sekmesinden bir ilaca doz planı ekleyebilirsin.';

  @override
  String get todayLoadFailed =>
      'Dozların yüklenemedi. Bağlantını kontrol edip tekrar dene.';

  @override
  String get doseActionFailed => 'İşlem kaydedilemedi. Tekrar dene.';

  @override
  String get addSchedule => 'Doz planı ekle';

  @override
  String get scheduleFormTitle => 'Doz planı';

  @override
  String get scheduleTimesLabel => 'Doz saatleri';

  @override
  String get addTime => 'Saat ekle';

  @override
  String get removeTime => 'Saati kaldır';

  @override
  String get scheduleDaysLabel => 'Günler';

  @override
  String get weekdayShortMon => 'Pzt';

  @override
  String get weekdayShortTue => 'Sal';

  @override
  String get weekdayShortWed => 'Çar';

  @override
  String get weekdayShortThu => 'Per';

  @override
  String get weekdayShortFri => 'Cum';

  @override
  String get weekdayShortSat => 'Cmt';

  @override
  String get weekdayShortSun => 'Paz';

  @override
  String get scheduleStartDateLabel => 'Başlangıç tarihi';

  @override
  String get scheduleEndDateLabel => 'Bitiş tarihi (isteğe bağlı)';

  @override
  String get clearEndDate => 'Bitiş tarihini temizle';

  @override
  String get doseNoteLabel => 'Doz notu (isteğe bağlı)';

  @override
  String get saveSchedule => 'Planı kaydet';

  @override
  String get scheduleSaveFailed => 'Plan kaydedilemedi. Tekrar dene.';

  @override
  String get scheduleTimesRequired => 'En az bir doz saati ekle.';

  @override
  String get scheduleTimeDuplicate => 'Bu saat zaten ekli.';

  @override
  String get scheduleDaysRequired => 'En az bir gün seç.';

  @override
  String get scheduleEndBeforeStart =>
      'Bitiş tarihi başlangıç tarihinden önce olamaz.';

  @override
  String get notificationChannelName => 'Doz hatırlatmaları';

  @override
  String get notificationChannelDescription =>
      'İlaç dozu zamanı geldiğinde hatırlatır.';

  @override
  String get notificationTitle => 'İlaç zamanı';

  @override
  String notificationBody(String name) {
    return '$name dozunu alma zamanı.';
  }

  @override
  String get validationRequired => 'Bu alan boş bırakılamaz.';

  @override
  String get validationInvalidEmail => 'Geçerli bir e-posta adresi gir.';

  @override
  String validationPasswordTooShort(int min) {
    return 'Şifre en az $min karakter olmalı.';
  }

  @override
  String get validationPasswordMismatch => 'Şifreler uyuşmuyor.';

  @override
  String get authErrorInvalidEmail => 'E-posta adresi geçersiz.';

  @override
  String get authErrorWrongCredentials => 'E-posta veya şifre hatalı.';

  @override
  String get authErrorEmailInUse => 'Bu e-posta ile zaten bir hesap var.';

  @override
  String get authErrorWeakPassword =>
      'Şifre çok zayıf. Daha uzun ve karmaşık bir şifre dene.';

  @override
  String get authErrorUserDisabled => 'Bu hesap devre dışı bırakılmış.';

  @override
  String get authErrorTooManyRequests =>
      'Çok fazla deneme yapıldı. Biraz bekleyip tekrar dene.';

  @override
  String get authErrorNetwork => 'Bağlantı kurulamadı. İnternetini kontrol et.';

  @override
  String get authErrorUnknown => 'Bir şeyler ters gitti. Lütfen tekrar dene.';
}
