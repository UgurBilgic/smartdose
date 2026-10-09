// lib/repositories/firestore_user_repository.dart
//
// UserRepository'nin Firestore uygulaması (koleksiyon: users, belge: uid).
//
// Belge ile model arasındaki dönüşümü UserProfile.fromMap ve toMap yapar;
// bu sınıf yalnızca Firestore çağrılarını yönlendirir. Başarısızlık
// durumunda Firestore'un fırlattığı hata olduğu gibi iletilir; ViewModel
// bunu genel bir hata olarak gösterir.
//
// Çevrimdışıyken yazma işlemleri sıraya alınır ve sunucu onaylayana kadar
// tamamlanmaz. Çevrimdışı davranış ileride (Faz 5) ayrıca ele alınacaktır.

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/enums/user_role.dart';
import '../models/user_profile.dart';
import 'user_repository.dart';

/// Kullanıcı profillerini Firestore'daki users koleksiyonunda tutar.
class FirestoreUserRepository implements UserRepository {
  /// [firestore] verilmezse varsayılan Firestore örneği kullanılır.
  FirestoreUserRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Kullanıcı belgelerinin tutulduğu koleksiyonun adı.
  static const String _collection = 'users';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(_collection);

  @override
  Future<UserProfile?> getProfile(String uid) async {
    final snapshot = await _users.doc(uid).get();
    final data = snapshot.data();

    // Belge yoksa ya da boşsa profil henüz oluşturulmamıştır.
    if (!snapshot.exists || data == null) return null;

    return UserProfile.fromMap(snapshot.id, data);
  }

  @override
  Future<void> createProfile(UserProfile profile) {
    return _users.doc(profile.id).set(profile.toMap());
  }

  @override
  Future<void> updateRole(String uid, UserRole role) {
    // update, belge yoksa hata verir; profil olmadan rol yazılamaz.
    return _users.doc(uid).update({'role': role.name});
  }
}