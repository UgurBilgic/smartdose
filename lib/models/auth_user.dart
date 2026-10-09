// lib/models/auth_user.dart
//
// Oturum açmış kullanıcının kimliğini temsil eder.
//
// Firebase'in User türünü ViewModel ve repository katmanlarından uzak tutmak
// için kullanılır; böylece bu katmanlar Firebase başlatılmadan, sahte
// (fake) repository'lerle test edilebilir. Yalnızca oturumun kimliğini
// taşır: görünen ad ve rol Firestore'daki UserProfile'da durur.
//
// Firestore'a yazılmadığı için toMap/fromMap yoktur. Sınıf değişmezdir
// (immutable).

/// Oturum açmış kullanıcının kimliği: uid ve e-posta adresi.
class AuthUser {
  const AuthUser({required this.uid, this.email});

  /// Kullanıcının benzersiz kimliği; Firestore'da users/{uid} belge kimliği.
  final String uid;

  /// Kullanıcının e-posta adresi; Firebase bu alanı boş bırakabilir.
  final String? email;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthUser && other.uid == uid && other.email == email;

  @override
  int get hashCode => Object.hash(uid, email);
}