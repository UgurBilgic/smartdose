// lib/models/user_profile.dart
//
// Bir kullanıcının profilini temsil eder (Firestore: users/{uid}).
//
// Sınıf değişmezdir (immutable). Belge kimliği [id] alanında durur ama
// belgenin içine yazılmaz; fromMap kimliği dışarıdan alır. Tarihler
// Firestore'da Timestamp, burada DateTime olarak tutulur ve dönüşüm
// yalnızca fromMap/toMap içinde yapılır.
//
// [role] kullanıcı rolünü seçene kadar null kalır. Boş alanlar belgeye
// yazılmaz. Zorunlu bir alan eksik ya da hatalıysa FormatException
// fırlatılır.

import '../core/utils/firestore_converters.dart';
import '../core/utils/map_readers.dart';
import 'enums/user_role.dart';

/// Kullanıcı profili: kimlik bilgileri, rol ve bildirim anahtarı.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.displayName,
    required this.email,
    this.role,
    this.fcmToken,
    required this.createdAt,
  });

  /// Firestore belge kimliği (kullanıcının uid değeri).
  final String id;

  /// Kullanıcının görünen adı.
  final String displayName;

  /// Kullanıcının e-posta adresi.
  final String email;

  /// Kullanıcının rolü; rol seçilene kadar null.
  final UserRole? role;

  /// Anlık bildirim (FCM) için cihaz anahtarı; yoksa null.
  final String? fcmToken;

  /// Profilin oluşturulduğu an (istemci saatiyle).
  final DateTime createdAt;

  /// Firestore belge verisinden bir [UserProfile] üretir.
  ///
  /// [id] belge kimliğidir, [map] içinde aranmaz. Zorunlu alan eksik ya da
  /// geçersizse [FormatException] fırlatır.
  factory UserProfile.fromMap(String id, Map<String, dynamic> map) {
    final roleName = MapReaders.optionalString(map, 'role');

    return UserProfile(
      id: id,
      displayName: MapReaders.requireString(map, 'displayName'),
      email: MapReaders.requireString(map, 'email'),
      role: roleName == null ? null : UserRole.fromName(roleName),
      fcmToken: MapReaders.optionalString(map, 'fcmToken'),
      createdAt: FirestoreConverters.requireDateTime(map, 'createdAt'),
    );
  }

  /// Firestore'a yazılacak veriyi üretir; [id] ve boş alanlar dahil edilmez.
  ///
  /// `?` işareti, değer null ise ilgili anahtarın haritaya hiç eklenmemesini
  /// sağlar.
  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'email': email,
      'role': ?role?.name,
      'fcmToken': ?fcmToken,
      'createdAt': FirestoreConverters.toTimestamp(createdAt),
    };
  }

  /// Verilen alanları değiştirilmiş bir kopya döndürür.
  ///
  /// Bir alanı null'a çekmek için kullanılamaz; [id] de değiştirilemez.
  UserProfile copyWith({
    String? displayName,
    String? email,
    UserRole? role,
    String? fcmToken,
    DateTime? createdAt,
  }) {
    return UserProfile(
      id: id,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      role: role ?? this.role,
      fcmToken: fcmToken ?? this.fcmToken,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserProfile &&
          other.id == id &&
          other.displayName == displayName &&
          other.email == email &&
          other.role == role &&
          other.fcmToken == fcmToken &&
          other.createdAt == createdAt;

  @override
  int get hashCode =>
      Object.hash(id, displayName, email, role, fcmToken, createdAt);
}