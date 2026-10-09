// lib/repositories/auth_repository_impl.dart
//
// AuthRepository'nin gerçek uygulaması: işlemleri AuthService'e iletir.
//
// Servis dışarıdan verilir; böylece testlerde Firebase'e bağlı olmayan
// sahte bir servis takılabilir. Bu sınıf şimdilik ek iş mantığı içermez,
// görevi ViewModel'i servis ayrıntısından ayırmaktır.

import '../models/auth_user.dart';
import '../services/auth_service.dart';
import 'auth_repository.dart';

/// [AuthService] üzerinden çalışan kimlik doğrulama repository'si.
class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._service);

  final AuthService _service;

  @override
  AuthUser? get currentUser => _service.currentUser;

  @override
  Stream<AuthUser?> get authStateChanges => _service.authStateChanges;

  @override
  Future<AuthUser> signUp({required String email, required String password}) {
    return _service.signUp(email: email, password: password);
  }

  @override
  Future<AuthUser> signIn({required String email, required String password}) {
    return _service.signIn(email: email, password: password);
  }

  @override
  Future<void> signOut() => _service.signOut();
}