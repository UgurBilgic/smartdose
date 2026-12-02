// test/views/home/patient_shell_test.dart
//
// PatientShell widget testleri: sekmeler, sekme geçişi, sekme durumunun
// korunması ve çıkış.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartdose/core/theme/app_theme.dart';
import 'package:smartdose/l10n/app_localizations.dart';
import 'package:smartdose/models/auth_user.dart';
import 'package:smartdose/models/enums/medication_source.dart';
import 'package:smartdose/models/enums/user_role.dart';
import 'package:smartdose/models/medication.dart';
import 'package:smartdose/models/user_profile.dart';
import 'package:smartdose/repositories/auth_repository.dart';
import 'package:smartdose/repositories/medication_repository.dart';
import 'package:smartdose/repositories/user_repository.dart';
import 'package:smartdose/viewmodels/auth_viewmodel.dart';
import 'package:smartdose/views/home/patient_shell.dart';

import '../../helpers/fake_repositories.dart';

/// Elle yazılmış sahte kimlik doğrulama repository'si.
class _FakeAuthRepository implements AuthRepository {
  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();

  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthUser?> get authStateChanges => _controller.stream;

  @override
  Future<AuthUser> signUp({
    required String email,
    required String password,
  }) async =>
      AuthUser(uid: 'uid-1', email: email);

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) {
    throw UnimplementedError('Bu testlerde kullanılmaz.');
  }

  @override
  Future<void> signOut() async {}

  /// close() sonucu beklenmez (aksi halde tearDown zaman aşımına uğrar).
  void dispose() {
    unawaited(_controller.close());
  }
}

/// Elle yazılmış sahte kullanıcı profili repository'si.
class _FakeUserRepository implements UserRepository {
  final Map<String, UserProfile> profiles = {};

  @override
  Future<UserProfile?> getProfile(String uid) async => profiles[uid];

  @override
  Future<void> createProfile(UserProfile profile) async {
    profiles[profile.id] = profile;
  }

  @override
  Future<void> updateRole(String uid, UserRole role) async {
    final profile = profiles[uid];
    if (profile != null) profiles[uid] = profile.copyWith(role: role);
  }
}

/// Elle yazılmış sahte ilaç repository'si. Her dinleyici önce güncel listeyi,
/// sonra sonraki değişiklikleri alır; [listenCount] dinleme sayısını tutar.
class _FakeMedicationRepository implements MedicationRepository {
  final StreamController<List<Medication>> _controller =
      StreamController<List<Medication>>.broadcast();
  List<Medication> _items = const [];

  /// Toplam dinleme sayısı.
  int listenCount = 0;

  /// Listeyi değiştirip tüm dinleyicilere yayar.
  void emit(List<Medication> list) {
    _items = list;
    _controller.add(list);
  }

  @override
  String newId(String uid) => 'med-new';

  @override
  Stream<List<Medication>> watchAll(String uid) async* {
    listenCount++;
    yield _items;
    yield* _controller.stream;
  }

  @override
  Future<void> save(String uid, Medication medication) async {}

  @override
  Future<void> delete(String uid, String medicationId) async {}

  void dispose() {
    unawaited(_controller.close());
  }
}

void main() {
  late _FakeAuthRepository authRepository;
  late _FakeMedicationRepository medicationRepository;
  late AuthViewModel viewModel;

  setUp(() {
    authRepository = _FakeAuthRepository();
    medicationRepository = _FakeMedicationRepository();
    viewModel = AuthViewModel(
      authRepository: authRepository,
      userRepository: _FakeUserRepository(),
      now: () => DateTime(2026, 1, 1, 9),
    );
  });

  tearDown(() {
    viewModel.dispose();
    authRepository.dispose();
    medicationRepository.dispose();
  });

  /// Hasta olarak giriş yapmış kullanıcıyla kabuğu basar.
  Future<void> pumpShell(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await viewModel.signUp(
      displayName: 'Ayşe',
      email: 'ayse@ornek.com',
      password: 'gizli123',
    );
    await viewModel.selectRole(UserRole.patient);
    expect(viewModel.status, AuthStatus.ready);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ChangeNotifierProvider<AuthViewModel>.value(
          value: viewModel,
          child: PatientShell(
            medicationRepository: medicationRepository,
            scheduleRepository: FakeScheduleRepository(),
            doseLogRepository: FakeDoseLogRepository(),
            uid: 'uid-1',
            now: () => DateTime(2026, 10, 18, 9),
          ),
        ),
      ),
    );
    // Akışların ilk verisi gelsin.
    await tester.pump();
    await tester.pump();
  }

  /// Alt gezinme çubuğundan [label] sekmesine geçer.
  Future<void> tapTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pump();
  }

  Medication medication(String id, String name) => Medication(
        id: id,
        name: name,
        expiryDate: DateTime(2027, 3, 31),
        addedVia: MedicationSource.manual,
        createdAt: DateTime(2026, 10, 18, 9),
      );

  testWidgets('üç sekme görünür ve Bugün sekmesi açılır', (tester) async {
    await pumpShell(tester);

    final bar = find.byType(NavigationBar);
    expect(find.descendant(of: bar, matching: find.text('Bugün')), findsOneWidget);
    expect(
      find.descendant(of: bar, matching: find.text('İlaçlarım')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bar, matching: find.text('İstatistik')),
      findsOneWidget,
    );
    expect(find.text('Bugün için planlanmış dozun yok.'), findsOneWidget);
  });

  testWidgets('İlaçlarım sekmesi ilaç listesini gösterir', (tester) async {
    await pumpShell(tester);

    await tapTab(tester, 'İlaçlarım');

    expect(find.text('Henüz ilaç eklemedin.'), findsOneWidget);
    expect(find.text('Bugün için planlanmış dozun yok.'), findsNothing);
  });

  testWidgets('İstatistik sekmesi yer tutucuyu gösterir', (tester) async {
    await pumpShell(tester);

    await tapTab(tester, 'İstatistik');

    expect(
      find.text('Haftalık uyum istatistiğin burada görünecek.'),
      findsOneWidget,
    );
  });

  testWidgets('sekme değiştirince liste korunur, akışlar yeniden açılmaz',
      (tester) async {
    await pumpShell(tester);
    medicationRepository.emit([medication('a', 'Parol')]);
    await tester.pump();

    await tapTab(tester, 'İlaçlarım');
    expect(find.text('Parol'), findsOneWidget);

    await tapTab(tester, 'Bugün');
    expect(find.text('Parol'), findsNothing);

    await tapTab(tester, 'İlaçlarım');
    expect(find.text('Parol'), findsOneWidget);
    // Bugün ve İlaçlarım sekmesi birer kez dinler.
    expect(medicationRepository.listenCount, 2);
  });

  testWidgets('Bugün sekmesindeki çıkış düğmesi oturumu kapatır',
      (tester) async {
    await pumpShell(tester);

    await tester.tap(find.byTooltip('Çıkış yap'));
    await tester.pumpAndSettle();

    expect(viewModel.status, AuthStatus.signedOut);
  });
}