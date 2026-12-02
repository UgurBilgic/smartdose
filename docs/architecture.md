# SmartDose Mimari Diyagramları

Diyagramlar Mermaid ile yazılmıştır; GitHub'da doğrudan çizilir.

## 1. Katmanlar

```mermaid
flowchart TD
    V["Views<br/>(ekranlar, widget'lar)"]
    VM["ViewModels<br/>(ChangeNotifier)"]
    R["Repositories<br/>(soyut sözleşmeler)"]
    S["Services<br/>(FirebaseAuth, yerel bildirim)"]
    F[("Firebase<br/>Auth + Firestore")]
    N[("Android<br/>bildirimleri")]
    M["Models<br/>(değişmez veri sınıfları)"]

    V -->|"dinler / çağırır"| VM
    VM --> R
    R --> S
    S --> F
    S --> N
    R -->|"Firestore"| F
    VM -.-> M
    R -.-> M
```

## 2. Kimlik doğrulama sınıfları

```mermaid
classDiagram
    class AuthRepository {
        <<abstract>>
        +AuthUser? currentUser
        +Stream~AuthUser?~ authStateChanges
        +signUp(email, password) Future~AuthUser~
        +signIn(email, password) Future~AuthUser~
        +signOut() Future~void~
    }
    class AuthRepositoryImpl
    class AuthService
    class UserRepository {
        <<abstract>>
        +getProfile(uid) Future~UserProfile?~
        +createProfile(profile) Future~void~
        +updateRole(uid, role) Future~void~
    }
    class FirestoreUserRepository
    class AuthViewModel {
        +AuthStatus status
        +AuthUser? user
        +UserProfile? profile
        +bool isBusy
        +AuthFailureCode? failure
        +signIn()
        +signUp()
        +signOut()
        +selectRole()
        +retryLoadProfile()
        +clearFailure()
    }
    class AuthUser {
        +String uid
        +String? email
    }
    class UserProfile {
        +String id
        +String displayName
        +String email
        +UserRole? role
        +DateTime createdAt
    }
    class AuthFailure {
        +AuthFailureCode code
    }

    AuthRepository <|.. AuthRepositoryImpl
    AuthRepositoryImpl --> AuthService
    UserRepository <|.. FirestoreUserRepository
    AuthViewModel --> AuthRepository
    AuthViewModel --> UserRepository
    AuthViewModel ..> AuthUser
    AuthViewModel ..> UserProfile
    AuthRepository ..> AuthFailure : fırlatır
```

## 3. Ekran seçimi (AuthGate)

```mermaid
stateDiagram-v2
    [*] --> initializing
    initializing --> signedOut : oturum yok
    initializing --> needsRole : profil var, rol yok
    initializing --> ready : profil ve rol var
    initializing --> profileUnavailable : profil okunamadı
    signedOut --> initializing : giriş / kayıt
    profileUnavailable --> initializing : tekrar dene
    needsRole --> ready : rol seçildi
    needsRole --> signedOut : çıkış
    profileUnavailable --> signedOut : çıkış
    ready --> signedOut : çıkış
```

| Durum              | Gösterilen ekran               |
| ------------------ | ------------------------------ |
| initializing       | SplashScreen                   |
| signedOut          | LoginScreen / RegisterScreen   |
| profileUnavailable | ProfileUnavailableScreen       |
| needsRole          | RoleSelectionScreen            |
| ready (hasta)      | PatientShell (Bugün / İlaçlarım / İstatistik) |
| ready (bakıcı)     | HomePlaceholderScreen (2. tura kadar) |

## 4. Firestore veri modeli

```mermaid
erDiagram
    USER ||--o{ MEDICATION : sahip
    USER ||--o{ SCHEDULE : sahip
    USER ||--o{ DOSELOG : sahip
    MEDICATION ||--o{ SCHEDULE : "planlanır"
    SCHEDULE ||--o{ DOSELOG : "kayıt üretir"

    USER {
        string uid
        string displayName
        string email
        string role
        timestamp createdAt
    }
    MEDICATION {
        string name
        timestamp expiryDate
        string gtin
        string serialNumber
        string batchNumber
        string activeIngredient
    }
    SCHEDULE {
        list times
        list daysOfWeek
        timestamp startDate
        timestamp endDate
    }
    DOSELOG {
        timestamp scheduledAt
        string status
        timestamp actedAt
    }
```

## 5. Hasta ekranları ve ViewModel'ler

```mermaid
flowchart LR
    PS["PatientShell"] --> T["TodayScreen"]
    PS --> ML["MedicationListScreen"]
    PS --> ST["StatsScreen"]
    PS --> RS["ReminderScheduler"]
    ML --> SC["ScanScreen"]
    ML --> MF["MedicationFormScreen"]
    ML --> SF["ScheduleFormScreen"]

    T --> TVM["TodayViewModel"]
    ML --> MLVM["MedicationListViewModel"]
    ST --> SVM["StatsViewModel"]
    SC --> SCVM["ScanViewModel"]
    MF --> MFVM["MedicationFormViewModel"]
    SF --> SFVM["ScheduleFormViewModel"]

    TVM --> DC["DoseCalculator"]
    SVM --> DC
    RS --> RP["ReminderPlanner"]
    RS --> NS["NotificationService"]
    SCVM --> GP["Gs1Parser"]
```

## 6. Doz durumu

```mermaid
stateDiagram-v2
    [*] --> pending : plan zamanı geldi (türetilir)
    pending --> taken : "aldım" (kaydedilir)
    pending --> skipped : "atla" (kaydedilir)
    pending --> missed : 2 saat geçti, kayıt yok (türetilir)
    missed --> taken : sonradan "aldım"
    missed --> skipped : sonradan "atla"
    taken --> [*]
    skipped --> [*]
```

## 7. Hatırlatma akışı

```mermaid
sequenceDiagram
    participant R as Repositories (Firestore akışları)
    participant S as ReminderScheduler
    participant P as ReminderPlanner
    participant N as LocalNotificationService

    R->>S: plan / ilaç / bugünün kayıtları değişti
    S->>P: plan(7 gün, bekleyen dozlar)
    P-->>S: List<Reminder>
    S->>N: replaceAll(reminders)
    N->>N: cancelAll + zonedSchedule (UTC)
    Note over S,N: Çıkışta cancelAll; alınan/atlanan doz için bildirim kalmaz
```
