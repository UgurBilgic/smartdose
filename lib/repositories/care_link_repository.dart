// lib/repositories/care_link_repository.dart
//
// Bakıcı davetleri ve hasta-bakıcı bağlantılarının soyut sözleşmesi
// (Firestore: invites/{code}, links/{patientUid_caregiverUid}).
//
// İş kuralları (kod biçimi, süre dolumu, kendi kodunu girme) ViewModel'dedir;
// repository yalnızca okur ve yazar. Ağ hatalarında
// CareLinkFailure(CareLinkFailureCode.network), kod çakışmasında
// CareLinkFailure(CareLinkFailureCode.codeTaken) fırlatılır; diğer hatalar
// olduğu gibi iletilir.

import '../models/care_link.dart';
import '../models/caregiver_invite.dart';

/// Davet ve bağlantı okuma/yazma sözleşmesi.
abstract class CareLinkRepository {
  /// Hasta ile bakıcı arasındaki bağlantının belge kimliği.
  static String idFor(String patientUid, String caregiverUid) =>
      '${patientUid}_$caregiverUid';

  /// Daveti kaydeder. Aynı kodlu davet zaten varsa
  /// CareLinkFailure(codeTaken) fırlatır (üzerine yazmaz).
  Future<void> createInvite(CaregiverInvite invite);

  /// [code] kodlu daveti okur; yoksa null döner.
  Future<CaregiverInvite?> getInvite(String code);

  /// Bağlantıyı kaydeder (aynı kimlikli bağlantı varsa üzerine yazar).
  Future<void> saveLink(CareLink link);

  /// [caregiverUid] bakıcısının bağlantılarını hasta adına göre sıralı izler.
  Stream<List<CareLink>> watchForCaregiver(String caregiverUid);
}
