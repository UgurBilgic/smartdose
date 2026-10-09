// lib/repositories/user_repository.dart
//
// Kullanıcı profili işlemlerinin soyut sözleşmesi (Firestore: users/{uid}).
//
// ViewModel yalnızca bu soyut sınıfı tanır; gerçek uygulama Firestore'u
// kullanır, testlerde ise sahte (fake) bir uygulama takılır. İmzalarda
// yalnızca UserProfile ve UserRole türleri geçer; Firestore türleri bu
// katmana sızmaz.
//
// Başarısızlık durumunda uygulamalar bir Exception fırlatır. ViewModel
// hatanın ayrıntısını bilmez ve genel bir hata mesajı gösterir.

import '../models/enums/user_role.dart';
import '../models/user_profile.dart';

/// Kullanıcı profilini okuma, oluşturma ve rolünü güncelleme sözleşmesi.
abstract class UserRepository {
  /// [uid] kullanıcısının profilini okur; profil yoksa null döner.
  Future<UserProfile?> getProfile(String uid);

  /// Yeni bir profil belgesi yazar (users/{profile.id}).
  ///
  /// Kayıttan hemen sonra çağrılır; bu aşamada rol henüz seçilmemiştir.
  Future<void> createProfile(UserProfile profile);

  /// [uid] kullanıcısının rolünü kaydeder; belgenin diğer alanlarına
  /// dokunmaz.
  Future<void> updateRole(String uid, UserRole role);
}