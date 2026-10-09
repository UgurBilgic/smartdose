// lib/viewmodels/auth_viewmodel.dart
//
// Kimlik doğrulama ve oturum durumunu yöneten ViewModel.
//
// Ekranlar yalnızca bu sınıfı dinler. Rota kararı [status] ile verilir:
//  - initializing: ilk oturum olayı bekleniyor ya da profil yükleniyor.
//  - signedOut: oturum yok.
//  - profileUnavailable: oturum var ama profil okunamadı/yazılamadı.
//  - needsRole: oturum ve profil var, rol henüz seçilmemiş.
//  - ready: rol seçilmiş, ana ekrana geçilebilir.
//
// Hatalar [failure] içinde bir AuthFailureCode olarak tutulur; AuthFailure
// olmayan her hata (örneğin Firestore) "unknown" koduna indirilir. Ekran,
// kullanıcıya gösterilecek metni bu koda göre .arb dosyasından seçer.
//
// Giriş ve kayıt sırasında Firebase da kendi oturum olayını yayar; bir
// işlem sürerken gelen olaylar yok sayılır, böylece aynı profil iki kez
// yazılmaz. Girdi doğrulaması (e-posta biçimi, boş ad, şifre uzunluğu) form
// katmanının işidir; bu sınıf yalnızca e-posta ve adı kırpar.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/errors/auth_failure.dart';
import '../models/auth_user.dart';
import '../models/enums/user_role.dart';
import '../models/user_profile.dart';
import '../repositories/auth_repository.dart';
import '../repositories/user_repository.dart';

/// Uygulamanın oturum durumu; rota kararı bu değere göre verilir.
enum AuthStatus {
  /// İlk oturum olayı bekleniyor ya da profil yükleniyor.
  initializing,

  /// Oturum yok.
  signedOut,

  /// Oturum var ama profil okunamadı ya da yazılamadı.
  profileUnavailable,

  /// Oturum ve profil var, rol henüz seçilmemiş.
  needsRole,

  /// Rol seçilmiş; ana ekrana geçilebilir.
  ready,
}

/// Kayıt, giriş, çıkış ve rol seçimini yöneten ViewModel.
class AuthViewModel extends ChangeNotifier {
  /// [now] profil oluşturulma anını üretir; verilmezse sistem saati
  /// kullanılır (testlerde sabit bir saat verilir).
  AuthViewModel({
    required AuthRepository authRepository,
    required UserRepository userRepository,
    DateTime Function()? now,
  })  : _auth = authRepository,
        _users = userRepository,
        _now = now ?? DateTime.now {
    _subscription = _auth.authStateChanges.listen(_onAuthStateChanged);
  }

  final AuthRepository _auth;
  final UserRepository _users;
  final DateTime Function() _now;
  late final StreamSubscription<AuthUser?> _subscription;

  AuthUser? _user;
  UserProfile? _profile;
  AuthFailureCode? _failure;
  bool _initialized = false;
  bool _profileUnavailable = false;
  bool _isBusy = false;
  bool _disposed = false;

  /// Kayıtta girilen ad; profil yazılana kadar saklanır ki yeniden denemede
  /// kaybolmasın.
  String? _pendingDisplayName;

  /// Rota kararını belirleyen oturum durumu.
  AuthStatus get status {
    if (!_initialized) return AuthStatus.initializing;
    if (_user == null) return AuthStatus.signedOut;
    if (_profileUnavailable) return AuthStatus.profileUnavailable;

    final profile = _profile;
    if (profile == null) return AuthStatus.initializing; // Profil yükleniyor.
    if (profile.role == null) return AuthStatus.needsRole;
    return AuthStatus.ready;
  }

  /// Oturum açmış kullanıcı; oturum yoksa null.
  AuthUser? get user => _user;

  /// Yüklenmiş kullanıcı profili; yoksa null.
  UserProfile? get profile => _profile;

  /// Bir işlem (giriş, kayıt, çıkış, rol kaydı) sürüyor mu.
  bool get isBusy => _isBusy;

  /// Son işlemin hata kodu; hata yoksa null.
  AuthFailureCode? get failure => _failure;

  /// E-posta ve şifre ile oturum açar. Sonuç [status] ve [failure] ile
  /// bildirilir.
  Future<void> signIn({required String email, required String password}) {
    return _perform(() async {
      final user = await _auth.signIn(email: email.trim(), password: password);
      await _startSession(user);
    });
  }

  /// Yeni hesap açar ve rolsüz bir profil oluşturur. Profil yazılamazsa
  /// hesap açık kalır ve durum [AuthStatus.profileUnavailable] olur;
  /// [retryLoadProfile] ile yeniden denenir.
  Future<void> signUp({
    required String displayName,
    required String email,
    required String password,
  }) {
    return _perform(() async {
      final user = await _auth.signUp(email: email.trim(), password: password);
      _pendingDisplayName = displayName.trim();
      await _startSession(user);
    });
  }

  /// Oturumu kapatır.
  Future<void> signOut() {
    return _perform(() async {
      await _auth.signOut();
      _clearSession();
    });
  }

  /// Rol seçim ekranında seçilen rolü kaydeder. Profil yüklenmemişse
  /// hiçbir şey yapmaz.
  Future<void> selectRole(UserRole role) {
    return _perform(() async {
      final profile = _profile;
      if (profile == null) return;

      await _users.updateRole(profile.id, role);
      _profile = profile.copyWith(role: role);
    });
  }

  /// Profil okunamadığında ya da yazılamadığında yeniden dener.
  Future<void> retryLoadProfile() {
    return _perform(() async {
      final user = _user;
      if (user == null) return;
      await _loadProfile(user);
    });
  }

  /// Gösterilen hatayı temizler.
  void clearFailure() {
    if (_failure == null) return;
    _failure = null;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription.cancel());
    super.dispose();
  }

  /// Başarılı giriş/kayıttan sonra oturumu kurar ve profili yükler.
  Future<void> _startSession(AuthUser user) async {
    _user = user;
    _profile = null;
    _profileUnavailable = false;
    await _loadProfile(user);
    _initialized = true;
  }

  /// Oturum değişikliklerini dinler: ilk açılışta oturumu geri yükler,
  /// oturumun dışarıdan kapanmasını yakalar. Bir işlem sürerken gelen
  /// olaylar yok sayılır.
  Future<void> _onAuthStateChanged(AuthUser? user) async {
    if (_isBusy) return;

    if (user == null) {
      _clearSession();
    } else if (user.uid != _user?.uid || _profile == null) {
      _user = user;
      await _loadProfile(user);
    }

    _initialized = true;
    _notify();
  }

  /// Profili okur; yoksa oluşturur. Başarısız olursa profil kullanılamaz
  /// olarak işaretlenir. Bu sırada oturum değiştiyse sonuç yok sayılır.
  Future<void> _loadProfile(AuthUser user) async {
    try {
      final profile = await _loadOrCreateProfile(user);
      if (_user?.uid != user.uid) return;

      _profile = profile;
      _profileUnavailable = false;
      _pendingDisplayName = null;
    } catch (_) {
      // Hatanın türü ekrana taşınmaz; kullanıcı "tekrar dene" ile devam eder.
      if (_user?.uid != user.uid) return;

      _profile = null;
      _profileUnavailable = true;
    }
  }

  /// Profili okur; belge yoksa (yeni kayıt ya da yarım kalmış kayıt) rolsüz
  /// bir profil oluşturur.
  Future<UserProfile> _loadOrCreateProfile(AuthUser user) async {
    final existing = await _users.getProfile(user.uid);
    if (existing != null) return existing;

    final email = user.email;
    if (email == null || email.isEmpty) {
      throw StateError('E-posta adresi olmadan profil oluşturulamaz.');
    }

    final profile = UserProfile(
      id: user.uid,
      displayName: _pendingDisplayName ?? _fallbackName(email),
      email: email,
      createdAt: _now(),
    );
    await _users.createProfile(profile);
    return profile;
  }

  /// Görünen ad verilmediğinde e-postanın @ işaretinden önceki kısmı.
  static String _fallbackName(String email) {
    final localPart = email.split('@').first;
    return localPart.isEmpty ? email : localPart;
  }

  /// Oturum bilgilerini sıfırlar.
  void _clearSession() {
    _user = null;
    _profile = null;
    _profileUnavailable = false;
    _pendingDisplayName = null;
  }

  /// Bir işlemi çalıştırır: meşgul bayrağını yönetir ve hataları koda çevirir.
  /// Bir işlem sürerken gelen ikinci çağrı yok sayılır.
  Future<void> _perform(Future<void> Function() action) async {
    if (_isBusy) return;

    _isBusy = true;
    _failure = null;
    _notify();

    try {
      await action();
    } on AuthFailure catch (error) {
      _failure = error.code;
    } catch (_) {
      _failure = AuthFailureCode.unknown;
    } finally {
      _isBusy = false;
      _notify();
    }
  }

  /// Dinleyicileri bilgilendirir; dispose edildikten sonra çağrılmaz.
  void _notify() {
    if (!_disposed) notifyListeners();
  }
}