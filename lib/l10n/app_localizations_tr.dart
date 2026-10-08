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
}
