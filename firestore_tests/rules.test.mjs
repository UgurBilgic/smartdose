// firestore_tests/rules.test.mjs
//
// firestore.rules için güvenlik kuralı testleri (Firestore emülatörü).
//
// Çalıştırma (firestore_tests klasöründe): npm install, sonra npm test.
// "npm test" emülatörü açar, testleri koşar ve emülatörü kapatır; gerçek
// Firebase projesine dokunmaz ("demo-" önekli sahte proje kullanılır).
//
// Kapsam: profil (oluşturma, rolün bir kez atanması, okuma, silme), hasta
// verileri (sahip ve bağlı bakıcı), davetler ve hasta-bakıcı bağlantıları.

import { after, before, beforeEach, describe, test } from 'node:test';
import { readFileSync } from 'node:fs';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Timestamp,
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  query,
  setDoc,
  updateDoc,
  where,
} from 'firebase/firestore';

const PATIENT = 'patient-1';
const CAREGIVER = 'caregiver-1';
const OTHER_CAREGIVER = 'caregiver-2';
const CODE = '123456';
const HOUR_MS = 60 * 60 * 1000;

let env;

/** Saatten [hours] sonrası (eksi değer geçmiş) Timestamp olarak. */
const hoursFromNow = (hours) => Timestamp.fromMillis(Date.now() + hours * HOUR_MS);

/** [uid] kullanıcısı olarak Firestore. */
const as = (uid) => env.authenticatedContext(uid).firestore();

/** Kurallar kapalıyken başlangıç verisi yazar. */
const seed = (write) =>
  env.withSecurityRulesDisabled((context) => write(context.firestore()));

/** Rolü atanmış profil verisi. */
const profile = (name, role) => ({
  displayName: name,
  email: `${name}@ornek.com`,
  createdAt: Timestamp.now(),
  role,
});

/** Geçerli davet verisi. */
const invite = (overrides = {}) => ({
  patientUid: PATIENT,
  patientName: 'Ayşe',
  createdAt: Timestamp.now(),
  expiresAt: hoursFromNow(24),
  ...overrides,
});

/** Geçerli bağlantı verisi. */
const link = (overrides = {}) => ({
  patientUid: PATIENT,
  caregiverUid: CAREGIVER,
  patientName: 'Ayşe',
  inviteCode: CODE,
  createdAt: Timestamp.now(),
  ...overrides,
});

const linkId = `${PATIENT}_${CAREGIVER}`;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-smartdose',
    firestore: {
      rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
    },
  });
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await seed(async (db) => {
    await setDoc(doc(db, 'users', PATIENT), profile('ayse', 'patient'));
    await setDoc(doc(db, 'users', CAREGIVER), profile('ali', 'caregiver'));
    await setDoc(doc(db, 'users', OTHER_CAREGIVER), profile('veli', 'caregiver'));
    await setDoc(doc(db, 'users', PATIENT, 'medications', 'm1'), { name: 'Parol' });
  });
});

describe('users', () => {
  test('kullanıcı kendi rolsüz profilini oluşturur', async () => {
    await assertSucceeds(
      setDoc(doc(as('new-user'), 'users', 'new-user'), {
        displayName: 'Yeni',
        email: 'yeni@ornek.com',
        createdAt: Timestamp.now(),
      }),
    );
  });

  test('başkasının profili ya da fazladan alan reddedilir', async () => {
    const data = { displayName: 'Yeni', email: 'y@ornek.com', createdAt: Timestamp.now() };
    await assertFails(setDoc(doc(as('new-user'), 'users', 'someone-else'), data));
    await assertFails(
      setDoc(doc(as('new-user'), 'users', 'new-user'), { ...data, role: 'patient' }),
    );
  });

  test('rol bir kez atanır, sonra değiştirilemez', async () => {
    await seed((db) =>
      setDoc(doc(db, 'users', 'new-user'), {
        displayName: 'Yeni',
        email: 'y@ornek.com',
        createdAt: Timestamp.now(),
      }),
    );
    const ref = doc(as('new-user'), 'users', 'new-user');

    await assertSucceeds(updateDoc(ref, { role: 'patient' }));
    await assertFails(updateDoc(ref, { role: 'caregiver' }));
  });

  test('profil yalnızca sahibince okunur ve silinemez', async () => {
    await assertSucceeds(getDoc(doc(as(PATIENT), 'users', PATIENT)));
    await assertFails(getDoc(doc(as(CAREGIVER), 'users', PATIENT)));
    await assertFails(deleteDoc(doc(as(PATIENT), 'users', PATIENT)));
  });
});

describe('hasta verileri', () => {
  test('sahibi okur ve yazar', async () => {
    const db = as(PATIENT);
    await assertSucceeds(getDoc(doc(db, 'users', PATIENT, 'medications', 'm1')));
    await assertSucceeds(
      setDoc(doc(db, 'users', PATIENT, 'schedules', 's1'), { medicationId: 'm1' }),
    );
  });

  test('bağlı olmayan bakıcı okuyamaz', async () => {
    await assertFails(getDoc(doc(as(CAREGIVER), 'users', PATIENT, 'medications', 'm1')));
  });

  test('bağlı bakıcı okur ama yazamaz', async () => {
    await seed((db) => setDoc(doc(db, 'links', linkId), link()));
    const db = as(CAREGIVER);

    await assertSucceeds(getDoc(doc(db, 'users', PATIENT, 'medications', 'm1')));
    await assertSucceeds(getDocs(collection(db, 'users', PATIENT, 'doseLogs')));
    await assertFails(
      setDoc(doc(db, 'users', PATIENT, 'doseLogs', 'd1'), { status: 'taken' }),
    );
    await assertFails(getDoc(doc(as(OTHER_CAREGIVER), 'users', PATIENT, 'medications', 'm1')));
  });
});

describe('invites', () => {
  test('hasta geçerli davet oluşturur, üzerine yazılamaz', async () => {
    const ref = doc(as(PATIENT), 'invites', CODE);
    await assertSucceeds(setDoc(ref, invite()));
    await assertFails(setDoc(ref, invite({ patientName: 'Başka' })));
  });

  test('geçersiz davetler reddedilir', async () => {
    const db = as(PATIENT);
    // 24 saatten uzun süre.
    await assertFails(setDoc(doc(db, 'invites', CODE), invite({ expiresAt: hoursFromNow(48) })));
    // Başka hastanın adına.
    await assertFails(setDoc(doc(db, 'invites', CODE), invite({ patientUid: 'x' })));
    // 6 rakam olmayan kod.
    await assertFails(setDoc(doc(db, 'invites', '12ab56'), invite()));
    // Bakıcı rolü davet oluşturamaz.
    await assertFails(
      setDoc(doc(as(CAREGIVER), 'invites', CODE), invite({ patientUid: CAREGIVER })),
    );
  });

  test('kodu bilen okur; listeleme ve oturumsuz okuma reddedilir', async () => {
    await seed((db) => setDoc(doc(db, 'invites', CODE), invite()));

    await assertSucceeds(getDoc(doc(as(CAREGIVER), 'invites', CODE)));
    await assertFails(getDocs(collection(as(CAREGIVER), 'invites')));
    await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'invites', CODE)));
  });
});

describe('links', () => {
  test('bakıcı geçerli davetle bağlantı kurar', async () => {
    await seed((db) => setDoc(doc(db, 'invites', CODE), invite()));
    await assertSucceeds(setDoc(doc(as(CAREGIVER), 'links', linkId), link()));
  });

  test('süresi dolmuş ya da olmayan davetle bağlantı reddedilir', async () => {
    await assertFails(setDoc(doc(as(CAREGIVER), 'links', linkId), link()));

    await seed((db) => setDoc(doc(db, 'invites', CODE), invite({ expiresAt: hoursFromNow(-1) })));
    await assertFails(setDoc(doc(as(CAREGIVER), 'links', linkId), link()));
  });

  test('yanlış kimlik, başka bakıcı adına ya da hasta rolüyle reddedilir', async () => {
    await seed((db) => setDoc(doc(db, 'invites', CODE), invite()));

    await assertFails(setDoc(doc(as(CAREGIVER), 'links', 'wrong-id'), link()));
    await assertFails(
      setDoc(
        doc(as(CAREGIVER), 'links', `${PATIENT}_${OTHER_CAREGIVER}`),
        link({ caregiverUid: OTHER_CAREGIVER }),
      ),
    );
    await assertFails(
      setDoc(doc(as(PATIENT), 'links', `${PATIENT}_${PATIENT}`), link({ caregiverUid: PATIENT })),
    );
  });

  test('taraflar okur, başkası okuyamaz; değiştirilemez, silinebilir', async () => {
    await seed((db) => setDoc(doc(db, 'links', linkId), link()));

    await assertSucceeds(getDoc(doc(as(CAREGIVER), 'links', linkId)));
    await assertSucceeds(getDoc(doc(as(PATIENT), 'links', linkId)));
    await assertFails(getDoc(doc(as(OTHER_CAREGIVER), 'links', linkId)));
    await assertSucceeds(
      getDocs(query(collection(as(CAREGIVER), 'links'), where('caregiverUid', '==', CAREGIVER))),
    );
    await assertFails(updateDoc(doc(as(CAREGIVER), 'links', linkId), { patientName: 'X' }));
    await assertSucceeds(deleteDoc(doc(as(PATIENT), 'links', linkId)));
  });
});
