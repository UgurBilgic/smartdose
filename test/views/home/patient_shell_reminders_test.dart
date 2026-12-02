// test/views/home/patient_shell_reminders_test.dart
//
// PatientShell bildirim testleri: kabuk açılınca hatırlatmaların planlanması
// ve çıkışta bildirimlerin silinmesi.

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
import 'package:smartdose/models/schedule.dart';
import 'package:smartdose/models/user_profile.dart';
import 'package:smartdose/repositories/auth_repository.dart';
import 'package:smartdose/repositories/medication_repository.dart';
import 'package:smartdose/repositories/schedule_repository.dart';
import 'package:smartdose/repositories/user_repository.dart';
import 'package:smartdose/viewmodels/auth_viewmodel.dart';
import 'package:smartdose/views/home/patient_shell.dart';

import '../../helpers/fake_notification_service.dart';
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

/// Sabit bir ilaç listesini hemen yayan sahte ilaç repository'si.
class _ValueMedicationRepository implements MedicationRepository {
  _ValueMedicationRepository(this.items);

  final List<Medication> items;

  @override
  String newId(String uid) => 'med-new';

  @override
  Stream<List<Medication>> watchAll(String uid) =>
      Stream<List<Medication>>.value(items);

  @override
  Future<void> save(String uid, Medication medication) async {}

  @override
  Future<void> delete(String uid, String medicationId) async {}
}

/// Sabit bir plan listesini hemen yayan sahte plan repository'si.
class _ValueScheduleRepository implements ScheduleRepository {
  _ValueScheduleRepository(this.items);

  final List<Schedule> items;

  @override
  String newId(String uid) => 's-new';

  @override
  Stream<List<Schedule>> watchAll(String uid) =>
      Stream<List<Schedule>>.value(items);

  @override
  Future<void> save(String uid, Schedule schedule) async {}

  @override
  Future<void> delete(String uid, String scheduleId) async {}

  @override
  Future<void> deleteForMedication(String uid, String medicationId) async {}
}

void main() {
  final parol = Medication(
    id: 'm1',
    name: 'Parol',
    expiryDate: DateTime(2027, 3, 31),
    addedVia: MedicationSource.manual,
    createdAt: DateTime(2026, 10, 1, 9),
  );

  final morningPlan = Schedule(
    id: 's1',
    medicationId: 'm1',
    times: const ['08:00'],
    daysOfWeek: const [1, 2, 3, 4, 5, 6, 7],
    startDate: DateTime(2026, 10, 1),
  );

  late _FakeAuthRepository authRepository;
  late FakeNotificationService notifications;
  late AuthViewModel viewModel;

  setUp(() {
    authRepository = _FakeAuthRepository();
    notifications = FakeNotificationService();
    viewModel = AuthViewModel(
      authRepository: authRepository,
      userRepository: _FakeUserRepository(),
      now: () => DateTime(2026, 1, 1, 9),
    );
  });

  tearDown(() {
    viewModel.dispose();
    authRepository.dispose();
  });

  /// Hasta olarak giriş yapmış kullanıcıyla bildirim servisli kabuğu basar.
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
            medicationRepository: _ValueMedicationRepository([parol]),
            scheduleRepository: _ValueScheduleRepository([morningPlan]),
            doseLogRepository: FakeDoseLogRepository(),
            uid: 'uid-1',
            notificationService: notifications,
            // 19 Ekim 2026 pazartesi, sabah 07:00.
            now: () => DateTime(2026, 10, 19, 7),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('kabuk açılınca izin ister ve hatırlatmaları yerelleştirilmiş '
      'metinle planlar', (tester) async {
    await pumpShell(tester);

    expect(notifications.permissionRequests, 1);
    expect(notifications.replaced, isNotEmpty);
    expect(notifications.replaced.last, hasLength(7));
    expect(notifications.replaced.last.first.medicationName, 'Parol');
    expect(notifications.textsUsed.last.title, 'İlaç zamanı');
    expect(
      notifications.textsUsed.last.bodyFor('Parol'),
      'Parol dozunu alma zamanı.',
    );
  });

  testWidgets('çıkış yapınca planlanmış bildirimler silinir', (tester) async {
    await pumpShell(tester);

    await tester.tap(find.byTooltip('Çıkış yap'));
    await tester.pumpAndSettle();

    expect(notifications.cancelCount, 1);
    expect(viewModel.status, AuthStatus.signedOut);
  });
}