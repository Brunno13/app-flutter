# 📱 App-Flutter

App-Flutter is a reusable **Android and iOS** template. Fork it to build an independent app with its own identity, environments and delivery process. A new login requires server confirmation. On restart, an eligible secure session opens cached content after any required biometric unlock while the app checks the session online. Profile displays the current account and provides sign-out.

[**API Quarkus**](https://github.com/Brunno13/api-quarkus) v1.2.0 is the reference backend for authentication. Set `API_BASE_URL` to enable sign-in with `POST /auth/login`. Each fork supplies its own endpoint and can adapt its backend contract in Data.

**Validated foundation (October 2026)** — Flutter **3.47.6** / Dart **3.13.5**, native flavors, feature-first MVVM, GetIt + Injectable, MobX, **ARCH000–ARCH009** and **44 passing tests** in the recorded baseline. See [AGENTS.md](AGENTS.md) for development and review rules.

### Screenshots

<table>
  <tr>
    <td align="center">
      <a href="docs/screenshots/home-dark.png"><img src="docs/screenshots/home-dark.png" width="180" alt="Home with summary cards in dark mode" /></a><br />
      <sub>Home (Dark)</sub>
    </td>
    <td align="center">
      <a href="docs/screenshots/menu-light.png"><img src="docs/screenshots/menu-light.png" width="180" alt="Menu with grouped features and an update badge in light mode" /></a><br />
      <sub>Menu (Light)</sub>
    </td>
    <td align="center">
      <a href="docs/screenshots/profile-dark.png"><img src="docs/screenshots/profile-dark.png" width="180" alt="Profile with avatar and theme preferences in dark mode" /></a><br />
      <sub>Profile (Dark)</sub>
    </td>
    <td align="center">
      <a href="docs/screenshots/security-light.png"><img src="docs/screenshots/security-light.png" width="180" alt="Security and Sessions with password, biometrics, and active sessions in light mode" /></a><br />
      <sub>Security &amp; Sessions (Light)</sub>
    </td>
  </tr>
</table>

---

## 🚀 Key Features

- **Reusable App Identity (implemented):** `ci/artifacts.env` is the canonical source for public product identifiers, names, schemes, and future artifact naming. `tool/configure_app.dart` applies and checks the supported Android/iOS configuration.
- **Native Environments (validated):** Independent `production` and `staging` app identities, shared Xcode schemes, Android product flavors, side-by-side installation, and custom deep links on Android and iOS simulators.
- **Application Foundation (implemented):** A single `lib/main.dart`, explicit bootstrap, runtime `AppEnvironment` and composition root with GetIt + Injectable.
- **App Configuration and Routing (implemented):** Per-environment non-sensitive `AppConfig` fed by the `API_BASE_URL` compile-time definition, validated strictly with no silent fallback, plus `go_router` navigation composed from feature public contracts with an explicit error page for unknown locations.
- **Reactive Theme and Design System (implemented):** MobX-backed `ThemeViewModel` switches between light/dark `ThemeData` using `Observer` without restarting the app. Profile stores the choice in ObjectBox for the confirmed account. A centralized Design System (`lib/shared/presentation/design_system/`) provides typed Light/Dark semantic tokens, the bundled `Inter` font (`assets/fonts/`), a single-swap `DsBrandPalette` for fork rebranding, and reusable mobile components.
- **Feature-First Boundaries (enforced):** A Dart Analyzer-based checker validates import/export boundaries, feature public APIs, Presentation/Domain/Data constraints, and permitted GetIt/MobX usage (`ARCH000–ARCH009`).
- **Quality Gate (validated):** Gitea requires the Woodpecker status `ci/woodpecker/pr/test` for PRs targeting `main`.
- **Offline data** uses ObjectBox as the reactive source for profile, avatar, localized Menu and Home, preferences and local notes. Session credentials stay in secure storage.
- **Networking Foundation (implemented):** Dio encapsulated by an adapter behind a pure-Dart `HttpTransport` port in `shared/`, with total failure mapping (timeout, cancellation, unavailability, HTTP status), negative tests against a loopback server, and `flutter_secure_storage` behind a `SecureStorage` port. Requests stay under the configured base path. Redirects return an HTTP failure without contacting the redirect target. No endpoint is configured by default. A cancellation token can group sequential or concurrent requests. Each request detaches when it finishes. Cancellation is permanent, so start a new scope with a new token.
- **Authentication:** Login, guarded routes, secure session restoration, refresh rotation, remote sign-out and optional cold-start biometric unlock (`local_auth`, AFT-29; Android runtime validation pending) are implemented. E2E and release workflows have their own validation steps.

---

## 🗺️ Project Roadmap

### ✅ Foundation and Native Environments

- [x] Bootstrap the Flutter 3.47.6 / Dart 3.13.5 app and validate development on Windows and macOS.
- [x] Establish iOS 15.0+ deployment support and validate Android/iOS debug builds.
- [x] Centralize the supported non-secret application identity in `ci/artifacts.env`.
- [x] Implement and test `tool/configure_app.dart --apply` / `--check`, including negative drift tests.
- [x] Validate `production` / `staging` Android and iOS flavors, default production selection, side-by-side installs and deep-link schemes.
- [x] Replace the sample counter app with a feature-first bootstrap and Home feature.
- [x] Introduce GetIt + Injectable, constructor-driven composition and strict runtime `AppEnvironment` selection.
- [x] Introduce MobX with a working light/dark theme and widget tests on both platforms/flavors.

### ✅ Testing and CI

- [x] Implement parser-based `ARCH000–ARCH009` architecture boundaries with positive and negative tests.
- [x] Validate **44 tests** on Windows, macOS and the Linux/amd64 CI container.
- [x] Build a dedicated Flutter 3.47.6 quality image without Android SDK/NDK.
- [x] Configure Woodpecker quality checks for PRs and pushes to `main`.
- [x] Require the Gitea quality context `ci/woodpecker/pr/test` for merges into `main`.
- [x] Validate the complete **PASS → FAIL → PASS** cycle using an intentional ARCH001 violation and its removal (PR #5).
- [x] AFT-17 — Document the development workflow and verify required CI, human approval and owner merge on PR #25.
- [x] AFT-18 — Validate the macOS quality gate and run Android and iOS debug builds for both flavors with Flutter 3.47.6 and Dart 3.13.5. Windows results remain historical. The CI image was unchanged and the existing CI result for the same commit was reused.

### ✅ Development and Quality Baseline

- [x] AFT-3 — Verify that generated-code drift blocks a pull request and that regeneration restores the required CI check.
- [x] Measure reported authored lines and check coverage of the current environment and theme behavior locally.
- [x] AFT-6 — Validate Opengrep blocking and recovery in Woodpecker.
- [x] AFT-7 — Validate the Trivy dependency gate in Woodpecker and assess the dedicated CI image.
- [x] AFT-8 — Completed the [local quality diagnostics](#local-quality-diagnostics-aft-8) for Dart duplication and Android Lint. Established both baselines, classified the findings and verified failure handling and recovery.

### ✅ Application and API Quarkus Integration

- [x] Introduce non-sensitive per-flavor configuration and `go_router`.
- [x] Version the ObjectBox schema and prove the write → watch → UI flow in one feature.
- [x] AFT-11 — Add Dio adapters, error mapping and secure credential storage.
- [x] AFT-12 — Integrate login, session confirmation, single-use refresh rotation and current-session revocation with API Quarkus v1.2.0.
- [x] Validate the API contract before adding profile, avatar and multi-device session management.
- [x] Centralize visual styles and persist Light, Dark and Auto for the active account.
- [x] AFT-29 — Add the Security & Sessions screen and optional cold-start biometric unlock (`local_auth`). Android runtime validation and iOS `InfoPlist.strings` localization remain pending.
- [x] AFT-33 — Apply the centralized Design System (typed Light/Dark tokens, bundled `Inter` font, reusable components and updated Auth, Home, Profile, Edit Profile and Security screens).

### 🔜 Builds and Distribution

- [ ] Validate manual Android and iOS build workflows on the appropriate executors, then validate both flavors with Patrol E2E.
- [ ] Evolve build and release automation; validate signing, protected tag-based releases, artifact distribution and a complete fork of the mobile and backend templates.

### Future Evaluation

- [ ] Measure feature business logic before setting percentage thresholds.
- [ ] Evaluate Shorebird OTA after standard release validation.
- [ ] Introduce offline mutation/outbox only when a feature requires it.

---

## 🛠️ Tech Stack

The table intentionally separates the **current implementation** from selected future technologies.

| Area | Technology | Status |
|---|---|---|
| Framework / Language | Flutter 3.47.6 / Dart 3.13.5 | Validated |
| Native flavors | Android product flavors / iOS shared schemes | Validated |
| Architecture | Feature-first MVVM foundation; layered feature boundaries | Implemented / enforced |
| Dependency injection | GetIt 9.3.x + Injectable 3.x | Implemented |
| Reactive state | MobX 2.7.x + `flutter_mobx` 2.4.x | Implemented (global theme and note slice) |
| Testing | `flutter_test` (unit, DI and widget tests) | 44 passed in the validated baseline |
| Static / architecture checks | `flutter analyze`; Analyzer 14.1.0; `tool/check_architecture.dart` | Blocking in CI |
| Code generation | `build_runner`, `injectable_generator`, `mobx_codegen`, `objectbox_generator` | Implemented; generated sources versioned |
| CI | Woodpecker with required Gitea status | Validated |
| Quality container | Dedicated Flutter 3.47.6 image on Linux/amd64 | Validated (quality only) |
| Navigation | `go_router` 18.x | Implemented |
| Offline database | ObjectBox 6.0.0-rc.1 | Profile, avatar, Menu, Home, settings and local notes |
| Networking / serialization | Dio 5.x / `json_serializable` | Dio implemented (AFT-11); JSON serialization planned |
| Authentication | API Quarkus authentication adapter | Login, restore, rotation and logout implemented |
| Secure storage / biometrics | `flutter_secure_storage` / `local_auth` | Secure storage implemented (AFT-11); biometrics implemented (AFT-29, Android runtime validation pending) |
| Connectivity / localization | `connectivity_plus` / `gen_l10n` + ARB | Localization implemented (AFT-27); connectivity planned |
| UI catalog / E2E | Widgetbook / Patrol | Planned |
| Secret scanning | Gitleaks 8.30.1 | Implemented in the test workflow |
| Static analysis (SAST) | Opengrep 2.1.0 with curated Dart/Flutter rules | Validated locally and in Woodpecker |
| Dependency scanning (SCA) | Trivy 0.77.0 on `pubspec.lock` | Validated locally and in Woodpecker |
| Duplication and native analysis | jscpd 5.4.4 and Android Lint (Gradle wrapper 9.3.1) | Validated locally on macOS in AFT-8 |
| Release distribution | Signed mobile builds and artifact publishing | Planned for this repository |

---

## 🏗️ Project Architecture

The application uses **one Dart entrypoint** and a composition root. Home and Menu synchronize localized display data through account-scoped ObjectBox queries. The note feature implements the offline vertical slice.

```text
lib/
├── main.dart
├── objectbox.g.dart                      # Generated and versioned
├── objectbox-model.json                  # Versioned schema history
├── app/
│   ├── app.dart
│   ├── bootstrap/
│   │   └── bootstrap.dart
│   ├── config/
│   │   └── app_config.dart
│   ├── di/
│   │   ├── dependency_injection.dart
│   │   └── dependency_injection.config.dart  # Generated and versioned
│   ├── environment/
│   │   └── app_environment.dart
│   ├── navigation/
│   │   ├── app_router.dart
│   │   ├── route_error_view.dart
│   │   └── session_controller.dart
│   └── theme/
│       ├── data/                              # ObjectBox theme preferences
│       ├── domain/                            # ThemeChoice and ThemePreferences
│       ├── app_theme.dart
│       ├── theme_view_model.dart
│       └── theme_view_model.g.dart            # Generated and versioned
├── features/
│   ├── auth/
│   │   ├── auth.dart                          # Public API
│   │   ├── data/                              # Payloads, secure record and Quarkus adapter
│   │   ├── domain/                            # Session, user, failures and repository contract
│   │   └── presentation/                      # Login route, views and MobX ViewModel
│   ├── home/
│   │   ├── home.dart                          # Public API
│   │   ├── data/                              # API adapter and feed snapshots
│   │   ├── domain/
│   │   └── presentation/
│   ├── menu/                                  # Localized catalog
│   ├── profile/                               # Profile and avatar
│   ├── security/                              # Biometrics, password and sessions
│   └── note/
│       ├── note.dart                          # Public API
│       ├── data/
│       │   └── objectbox/
│       │       ├── note_entity.dart           # Storage entity, Data-only
│       │       ├── note_mapper.dart           # Entity <-> Domain boundary
│       │       └── objectbox_notes_repository.dart
│       ├── domain/
│       │   ├── errors/notes_failure.dart
│       │   ├── models/
│       │   │   └── note.dart                  # Pure Domain model
│       │   └── repositories/
│       │       └── notes_repository.dart      # Pure Dart contract
│       └── presentation/
│           ├── routes/notes_route.dart
│           ├── viewmodels/
│           │   ├── notes_view_model.dart
│           │   └── notes_view_model.g.dart    # Generated and versioned
│           └── views/
│               ├── notes_page.dart
│               └── notes_view.dart
└── shared/
    ├── data/
    │   ├── network/
    │   │   ├── dio_failure_mapper.dart        # Total Dio -> Domain failure mapping
    │   │   ├── retry_after.dart
    │   │   └── dio_http_transport.dart        # Dio adapter, Data-only
    │   └── security/
    │       └── flutter_secure_storage_adapter.dart
    └── domain/
        ├── network/
        │   ├── cancellation_token.dart
        │   ├── http_request.dart              # Validated request value object
        │   ├── http_response.dart
        │   ├── http_transport.dart            # Pure Dart port
        │   └── network_failure.dart           # Sealed failure contract
        └── security/
            └── secure_storage.dart            # Pure Dart port
```

Additional project infrastructure:

```text
ci/artifacts.env
ci/docker/flutter-quality/Dockerfile
scripts/quality_flutter.sh
scripts/check_generated_code.sh
scripts/fetch_objectbox_library.sh
tool/configure_app.dart
tool/check_architecture.dart
tool/architecture/architecture_checker.dart
test/app/
test/tool/architecture_checker_test.dart
test/widget_test.dart
.woodpecker/test.yml
```

### Dependency Flow

The long-term layered model remains:

```text
Presentation ─────► Domain ◄───── Data
```

The current `HomeView` is intentionally UI-only. The global theme state lives in `app/theme` and is passed to Profile through a mode and callback. Home observes the profile snapshot and falls back to the session name. The bootstrap resolves `ThemeViewModel` through GetIt and passes it to `App`. The note feature is the first complete stack: its Domain contract and model are framework-independent, the ObjectBox implementation stays inside Data, and Presentation consumes only the Domain contract through a factory-scoped ViewModel. The `shared/` area hosts the backend-independent foundation: pure-Dart ports in `shared/domain`, the Dio adapter and platform secure storage in `shared/data`, composed by the DI root and consumed only through contracts.

---

## 📏 Architecture Guidelines

The committed checker uses the **Dart Analyzer parser** for imports and exports (including relative and conditional directives), excluding recognized generated files. It runs using `dart run tool/check_architecture.dart` and fails with a non-zero exit code.

| Rule | Enforced restriction |
|---|---|
| `ARCH000` | Invalid Dart syntax in checked source files |
| `ARCH001` | `features/**` cannot depend on `app/**` |
| `ARCH002` | `shared/**` cannot depend on `app/**` or `features/**` |
| `ARCH003` | `features/**` and `shared/**` cannot import/export GetIt |
| `ARCH004` | Relative imports/exports from `features/**` and `shared/**` cannot escape `lib/` |
| `ARCH005` | Cross-feature imports/exports must use the target feature's public barrel (`features/<name>/<name>.dart`) |
| `ARCH006` | Feature Domain cannot import local Data or Presentation |
| `ARCH007` | Feature Data cannot import local Presentation |
| `ARCH008` | MobX is restricted to feature/shared Presentation, `app/theme` and `app/app.dart` |
| `ARCH009` | Direct GetIt imports are restricted to `app/bootstrap` and `app/di`; re-exporting is forbidden |

Example public API:

```dart
import 'package:app_flutter/features/home/home.dart';
```

A feature must not deep-import another feature's `presentation/`, `domain/` or `data/` implementation. GetIt belongs to application composition; Views and business code receive their dependencies through constructors or explicit parameters.

The `app_arch_lints` analyzer plugin is **not implemented**: the current, blocking architecture gate is the versioned custom command above. The checker validates direct source-level rules, not every possible transitive or runtime dependency.

---

## 🧩 Base App Configuration

For a new fork, edit the public identity in [`ci/artifacts.env`](ci/artifacts.env). The identity tool reads these keys:

```text
APP_DISPLAY_NAME
DART_PACKAGE_NAME
ANDROID_NAMESPACE
ANDROID_APPLICATION_ID
IOS_BUNDLE_IDENTIFIER
IOS_BUNDLE_NAME
APP_SCHEME
APP_STAGING_NAME_SUFFIX
APP_STAGING_ID_SUFFIX
APP_STAGING_SCHEME_SUFFIX
```

Artifact naming (`ARTIFACT_BASENAME`) and distribution settings in the same file are separate from the identity contract. The identity tool does not validate them.

After deliberate identity edits, apply and validate the supported native configuration:

```bash
dart run tool/configure_app.dart --apply
dart run tool/configure_app.dart --check
```

For normal local development and CI, use **`--check` only** to detect drift. Positive, negative and idempotency tests were performed on Windows and macOS.

- `--apply` writes the package name in `pubspec.yaml`, supported Android identity settings and activity location, and selected iOS configuration and project settings.
- `--check` also verifies existing flavor definitions, shared Xcode schemes and build configurations. Review failures manually. Running `--apply` does not recreate every checked file.
- If you change `DART_PACKAGE_NAME`, update Dart package imports in source, tools and tests, regenerate affected code and review the diff. Verify both flavors and their deep links on both platforms.

The runtime `AppEnvironment` is selected strictly from Flutter's `appFlavor` (`production` or `staging`); unsupported or missing flavors fail instead of silently falling back. The project uses a single `lib/main.dart`, with `flutter.default-flavor: production` configured in `pubspec.yaml`.

### API base URL

Each fork supplies its own public endpoint. An explicit `API_BASE_URL` takes precedence, including a blank value to disable sign-in. When the definition is absent, production builds can use a local `assets/production/api-base-url.txt` containing a single HTTPS base URL. This file is ignored by Git. The production asset directory is bundled with the app, so keep credentials and secrets out of it. Staging requires its own build definition. Rebuild after changing the URL. Without a configured endpoint, Login displays a configuration notice and disables credential entry. Invalid values stop startup. Production requires HTTPS. Staging also accepts HTTP on `localhost`, `127.0.0.1` and `[::1]` for local development. A base path and a port from 1 to 65535 are optional. Credentials, query strings and fragments are rejected.

Use a separate file per flavor when passing `--dart-define-from-file`, and pair it with the matching `--flavor`. The flavor alone cannot verify which deployment a hostname serves. Replace these example hosts with your fork's approved endpoints.

```bash
flutter run --flavor staging --dart-define=API_BASE_URL=https://staging.example.org
flutter run --flavor production --dart-define=API_BASE_URL=https://api.example.org
flutter test --dart-define=API_BASE_URL=https://api.example.org test/app
```

Keep signing keys, storage credentials and CI tokens out of build definitions and client binaries.

### Checking an API integration

Use a dedicated test account on an approved HTTPS deployment. Sign in, check the greeting and open Profile. Verify the name and email. Restart the app and check that the same session opens Home. Verify renewal and select Sign Out in Profile. Restart again and verify that the login page appears. Use a separate disposable session for a server-side reuse test. Never log credentials, raw responses or authorization headers.

Run the local regression tests with the host ObjectBox library available.

```bash
flutter test test/app/session_regression_test.dart test/app/app_auth_test.dart test/features/auth
python3 scripts/test_android_backup.py
```


---

## 🔄 Reactive Offline-First Model

Profile, avatar, Menu and Home synchronize from the API. Local notes use the same reactive read path. Active sessions and mutations require a live connection.

ObjectBox is the local source of truth for persistent offline-capable data.

```text
Remote API
    │
    ▼
Repository
    │ write / synchronize
    ▼
ObjectBox
    │ reactive query / watch()
    ▼
Repository Stream<DomainModel>
    │
    ▼
ViewModel / MobX
    │
    ▼
Observer
    │
    ▼
View
```

A refresh updates the local source of truth. The UI reacts to the resulting database change instead of depending directly on the API response.

### Synchronization Center

Open **Profile → Synchronization** to refresh app settings or a registered
offline-first feature. Home and Menu manual refreshes update both cached
snapshots. The Synchronization Center saves the latest successful sync for each
module in ObjectBox, scoped to the API environment and account.

Register offline-first modules through `bootstrap(syncModules: ...)` and connect
their navigation with `onOpenFeature` and `onOpenHomeWidget`. A module reads its
queue for the supplied session, checks its execution scope before sending work
or acknowledging queued changes, and reuses the configured transport. Tag a
request with `syncModuleId` when it depends on that module's pending changes.
Foreground recovery checks API reachability before syncing pending work. The
logout confirmation warns when the current session has unsynced modules.
ObjectBox entities are intentionally separated from Domain models:

```text
ObjectBox Entity
      │ mapper
      ▼
Domain Model
      │
      ▼
ViewModel / UI State
```

`lib/objectbox-model.json` is versioned and forms the schema history; the generated `lib/objectbox.g.dart` is reproducible offline from the versioned generators.

Profile and avatar snapshots are keyed by environment, normalized API URL and account UUID. Menu and Home also use the active API language. Switching languages retains translations. Access denial invalidates affected catalogs across languages even when the other tab has never opened. Only modeled fields enter ObjectBox. Home summaries use an explicit allowlist per feature and schema version. Unknown versions retain the card metadata only. Extend the encoder and its tests before enabling a new renderer.

A failed local profile write offers a reload so the user can verify what the server accepted. The app never replays the mutation automatically. The Notes example is absent from navigation. Its isolated tests and per-account data remain available.

The note slice stores non-sensitive notes only. `NoteEntity` (Data) never leaves the Data layer: `NoteMapper` converts it to the pure `Note` domain model, `ObjectBoxNotesRepository` exposes `Stream<List<Note>>` backed by a storage watch, and the factory-scoped `NotesViewModel` observes that stream. The store has an explicit lifecycle — opened lazily by the composition root from the platform documents directory and closed on container reset — and a real write → watch → repository → ViewModel test runs against a temporary database on the host, including close/reopen recovery.


---

## 🧠 MVVM and Reactive State

Profile offers **Light**, **Dark** and **Auto**. Auto follows the device appearance. Light is the default. Bootstrap applies the preference for a locally restored account before rendering Home. A fresh login starts in Light. Sign Out clears the preference locally even if remote revocation fails. A failed preference write shows a warning and keeps the selection for the current session.

`ThemeViewModel` owns an observable `ThemeMode`. Profile calls `setMode` through an injected callback. The app observes changes and updates `MaterialApp.router` using `AppTheme.light` and `AppTheme.dark`.

### Building a screen with the shared theme

- Consume the centralized Design System via [`lib/shared/presentation/design_system/design_system.dart`](lib/shared/presentation/design_system/design_system.dart) (`context.dsColors`, `context.dsTypography`, `context.dsLayout`) and reuse its components (`DsButton`, `DsTextInput`, `DsPasswordInput`, `DsCard`, `DsListItem`, `DsAvatar`, `DsAlert`, `DsSnackbar`, `DsDialog`, `DsBottomSheet`, `DsTabs`, `DsAppBar`, `DsBottomNavigation`, `DsIconBox`, `DsSectionHeader`, `DsLink`, among others).
- [AppTheme](lib/app/theme/app_theme.dart) composes `ThemeData.light` and `ThemeData.dark` from those typed tokens using the bundled `Inter` font (`assets/fonts/`). Forks can rebrand accents from a single swap point by passing a custom `DsBrandPalette` to `AppTheme.buildLight` and `AppTheme.buildDark`.
- Use [AppLayout](lib/shared/presentation/app_layout.dart) and `AppContent` for safe areas, scrolling and width limits. Keep text scaling enabled, respect OS Reduce Motion (`DsMotion.resolve`), and verify narrow screens in both Light and Dark themes.
- The shell owns the bottom divider and three persistent destinations (Home, Menu, Profile) via `DsBottomNavigation`, keeping `44pt+` touch targets and platform-appropriate bottom safe-area padding.

For future features, MobX stays in Presentation, Domain remains framework-independent, and shared data should generally be exposed via repositories rather than global feature ViewModels.

---

## 🔐 Security

### Session lifecycle

A configured build requires a new login unless secure storage contains a valid record within both the renewal and absolute deadlines. The optional biometric gate still applies on cold start. Cached display data never grants authorization. An unconfigured build disables sign-in.

| Operation | Behavior |
| --- | --- |
| `POST /auth/login` | Send the email and password as entered. Validate the Bearer type, access lifetime, refresh credential, renewal deadline, absolute deadline and user. A positive decimal `Retry-After` of up to 3,600 seconds delays further attempts after HTTP 429. |
| `GET /auth/session` | Confirm the UUID, session ID and absolute expiry before completing a new login or in the background after local restoration. A mismatched identity ends the session. |
| `POST /auth/refresh` | Send only the single-use refresh token. Concurrent callers share one exchange. Local expiry and a 401 during startup share a single renewal budget. A 403 never triggers a renewal. |
| `POST /auth/logout` | Close local access, invalidate pending work and send the available Bearer once. Only HTTP 204 confirms remote revocation. The UI reports missing confirmation separately from credentials that could only be blocked or could not be cleared locally. |

Access lifetime starts when the request begins. On resume the app checks the access window again. Local restoration and remote verification have separate outcomes. A temporary identity check failure preserves eligible local access. A confirmed revocation ends it immediately. A late 401 for an older access token can reuse a successor for one GET. Writes require explicit user action.

Before sending a refresh, the app retires the stored pair. Only a verified connection failure before transmission permits restoring a still-eligible pair. An ambiguous delivery, lost response, invalid payload or failed save requires a new login. The client saves a validated successor with its deadlines before publishing it.

Sign Out closes local access immediately. Cleanup attempts each cache and preference independently. It reports cleanup failures separately from credential deletion and remote revocation. Anonymous startup retries cleanup. User-authored notes remain isolated by account.

### ObjectBox

May store:

- offline application data;
- non-sensitive cached profile data;
- local preferences when appropriate;
- non-sensitive session metadata.

The implemented offline slice follows this policy: the note schema stores non-sensitive fields only, and no token, credential or secret field exists in the schema.

### Secure Storage

The Domain layer defines `SecureStorage`. Its Data adapter uses `flutter_secure_storage` for sensitive values. The app stores one record per environment and normalized API base URL. The record contains the token pair, deadlines and confirmed identity. Passwords are never persisted. The app serializes record changes and uses an empty file in application support to block restoration if secure deletion fails. The file contains no credentials or user data. Apple items are pinned to `first_unlock_this_device`, and Android uses Keystore-wrapped AES-GCM storage.

On Android, the adapter waits for pending encrypted preference writes before completing a save or deletion. A background platform channel performs an empty commit on the default `FlutterSecureStorage` preferences used by plugin 11.2.0. The channel receives no keys or credentials. Recheck this namespace and test an immediate process restart after rotation and logout whenever changing the plugin or its configuration.

Android excludes the default secure storage preferences, wrapped keys and configuration from Auto Backup and device transfers. Other app data remains eligible. Review both XML rule sets when changing the storage namespace or plugin version. Run `python3 scripts/test_android_backup.py` to validate the manifest and exclusions.

On iOS, `first_unlock_this_device` prevents migration to a different device. A reinstall or same-device restore may retain Keychain items. Restoration enforces local eligibility and optional biometric unlock, then checks the session with the backend.

Credentials must never be stored in:

- ObjectBox entities;
- UI models;
- logs;
- user-facing error messages.

### Biometric unlock

Optional biometric unlock lives in `lib/features/security/` and is configured on the **Security** screen (`/profile/security`), opened from **Security & Sessions** in Profile. **Change Password** and **Active Sessions** require a live server connection.

- Uses `local_auth` with strict availability: the toggle is enabled only when the device supports biometrics (`isDeviceSupported` and `canCheckBiometrics`) **and** at least one biometric is enrolled (`getAvailableBiometrics` is non-empty).
- Requires `biometricOnly: true` confirmation (no device PIN/pattern/passcode fallback) both to **enable** and to **disable** the setting.
- Locks private routes on **cold start only** when a session is restored (returning from the background does not re-challenge). Cancellation, failure, temporary or permanent lockout, removed biometrics, and unreadable preference states fail closed, offering retry when eligible or sign-out to email/password login.
- Persists only the boolean preference in ObjectBox scoped by environment, normalized API URL and user UUID. A new login starts disabled and sign-out clears it locally. Biometrics protect local app access only and never replace remote authentication or `flutter_secure_storage`.
- Native setup: Android uses `FlutterFragmentActivity` (preserving the secure-storage `flush` channel) with `USE_BIOMETRIC`; iOS declares `NSFaceIDUsageDescription` in `Info.plist`. Android emulator/device verification and `InfoPlist.strings` localization remain pending.


---

## 🌍 Environments

Native **production and staging flavors are implemented and validated** on Android and iOS. They share the single Dart entrypoint `lib/main.dart`.

| Environment | Android application ID / iOS bundle ID | Display name | URL scheme |
|---|---|---|---|
| `production` (default) | `com.brunno.app` | `App Flutter` | `app-flutter://` |
| `staging` | `com.brunno.app.staging` | `App Flutter (staging)` | `app-flutter-staging://` |

`flutter: default-flavor: production` in `pubspec.yaml` makes an omitted `--flavor` select production for validated Android/iOS debug builds. Android uses `productFlavors`; iOS uses the shared `production` / `staging` Xcode schemes and the corresponding `Debug-*`, `Profile-*`, and `Release-*` configurations.

Distinct installations and custom URL schemes have been tested side by side on an Android emulator and iOS Simulator. Invalid schemes did not resolve. This does **not** establish signed release readiness or device distribution.

Non-sensitive runtime endpoints/configuration use `AppConfig`, fed by the `API_BASE_URL` compile-time definition per build; no endpoint is configured by default. Native identity flavors do not by themselves configure different API endpoints. Production must not inherit development, local-network, or E2E security exceptions.


---

## 🚀 Running Locally

### Prerequisites

- Flutter **3.47.6**, Dart **3.13.5** (validated baseline).
- Android Studio/SDK for Android development.
- macOS with Xcode for iOS development (the validated Mac baseline used Xcode **26.6**); minimum iOS target **15.0**.
- The automated test suite requires no backend or live credentials. Flutter supplies ObjectBox on Android and iOS (Swift Package Manager on iOS).

### Dependencies and Code Generation

Use the validated SDK before resolving dependencies. The Dart constraint in `pubspec.yaml` allows later versions. Validation starts with `flutter pub get --enforce-lockfile` so an inconsistent lockfile stops the quality script before formatting. Investigate failures before changing the resolution. For an intentional dependency update, resolve the approved changes separately, review the `pubspec.lock` diff and rerun strict validation.

To regenerate the committed files after changing generator inputs, run

```bash
flutter pub get --enforce-lockfile
dart run build_runner build
```

Review the generated MobX and Injectable diffs before committing.

### Localization (English and Portuguese)

The app shares one message catalog across features. Flutter generates
`AppLocalizations` from `lib/l10n/app_en.arb` (the template) and
`lib/l10n/app_pt.arb`. Commit the generated `lib/l10n/app_localizations*.dart`
files alongside the catalogs.

`MaterialApp.router` uses the generated delegates and supported locales.
It checks device preferences in order by language code. For example,
`es-ES, pt-BR, en` selects Portuguese. English is the fallback. Changing
the device language preserves the current route, tab, session, theme and
form input. The app has no manual language selector.

Resolve typed failures in Presentation with `AppLocalizations.of(context)!`.
Keep complete sentences in the catalog. Use ICU plurals and typed
placeholders with `format: decimalPattern` for localized numbers. For a
rate limit, zero seconds allows an immediate retry. An absent delay
uses the generic message. Preserve brand names, user content, logs,
protocol codes and persisted values such as the theme choice `auto`.

To add a message, include the same semantic key, a description and matching
typed parameters in every catalog. Run `flutter gen-l10n` and test both
languages. To add a language, create a complete `app_<language>.arb`,
update `preferred-supported-locales` in `l10n.yaml`, the required languages
in `tool/check_localizations.dart`, iOS `CFBundleLocalizations` and Xcode
`knownRegions`. Regenerate the files and update the locale tests.

### Checking generated files

Run `bash scripts/quality_flutter.sh` directly on a fresh checkout before
running any other Flutter commands. The script snapshots `lib/l10n`
before `flutter pub get --enforce-lockfile` and fails if Flutter rewrites
the checked files. Review any changes before retrying. The catalog check
requires both languages, matching keys, descriptions, non-empty messages
and matching declarations for every parameter in use.

macOS, Linux and Windows (Git Bash) share the same generated-code check. AFT-3 validated generation on macOS, Windows and Linux CI.

With dependencies cached, run `bash scripts/check_generated_code.sh`
to check generation in isolation. It copies the sources and configuration
to a temporary directory, removes generated localization, MobX and
Injectable files there, then runs offline dependency resolution with the
lockfile enforced, `flutter gen-l10n` and `dart run build_runner build`.
It compares both source directories byte for byte, including local edits.
Missing, extra or changed outputs fail the check.

To reproduce a failure in a disposable checkout, change `@injectable` to `@singleton` in `lib/features/auth/presentation/viewmodels/auth_view_model.dart` without regenerating. Expect exit code 1 and a difference in `dependency_injection.config.dart`. Undo that annotation change and rerun the check to confirm `GENERATED_CODE_CHECK=PASS`.

### Native library for host tests

Before running the test suite or the quality script on macOS, Linux x64 or Windows x64 (Git Bash), run this from the project root:

```bash
bash scripts/fetch_objectbox_library.sh
```

The script verifies the ObjectBox C 6.0.0-rc archive with SHA-256 before extracting the library into the ignored `.objectbox-bin/` directory. CI runs this step before the Flutter gate. For an offline run, prepare the library in advance or set `OBJECTBOX_LIBRARY_PATH` to the absolute path of a trusted matching library. Keep `lib/objectbox-model.json` under version control to preserve schema IDs.

### Identity, Architecture, Generated Code, Formatting and Tests

```bash
dart format --output=none --set-exit-if-changed lib test tool
dart run tool/configure_app.dart --check
dart run tool/check_architecture.dart
dart run tool/check_localizations.dart
bash scripts/check_generated_code.sh
flutter analyze
rm -f -- coverage/lcov.info
flutter test --coverage
dart run tool/check_coverage.dart
```

These are the same validation commands used by [`scripts/quality_flutter.sh`](scripts/quality_flutter.sh) in CI, after dependency resolution.

### Android

```bash
flutter run --flavor production
flutter run --flavor staging

flutter build apk --debug --flavor production
flutter build apk --debug --flavor staging
```

### iOS (macOS only)

```bash
flutter run --flavor production
flutter run --flavor staging

flutter build ios --debug --flavor production --no-codesign
flutter build ios --debug --flavor staging --no-codesign
```

The two flavors were run in Android emulators and an iOS Simulator, and both support switching the theme. Debug/unsigned builds do **not** imply release signing or device distribution is ready.

---

## 🧪 Testing & Quality

### Current Validated Baseline

The October 2026 baseline recorded **44 passing tests** across two groups. The suite included **35 checker tests** for the architecture gate and **9 application tests** (environment, dependency injection, MobX and widgets). These passed on Windows, macOS and the dedicated Linux/amd64 Flutter CI image.

| Check | Command / contract | Validated baseline |
|---|---|---|
| Identity | `dart run tool/configure_app.dart --check` → `APP_IDENTITY_CHECK=PASS` | Blocking |
| Architecture | `dart run tool/check_architecture.dart` → `ARCHITECTURE_CHECK=PASS` | Blocking |
| Formatting | `dart format --output=none --set-exit-if-changed lib test tool` | Blocking |
| Generated code | `bash scripts/check_generated_code.sh` → `GENERATED_CODE_CHECK=PASS` | Blocking in the quality script |
| Analysis | `flutter analyze` | Blocking; 0 issues |
| Tests and coverage | `flutter test --coverage` and `dart run tool/check_coverage.dart` | Blocking for tests, report integrity and behavior presence |
| Duplication (diagnostic) | `bash scripts/check_duplication.sh` → `DUPLICATION_CHECK=PASS` | 2 clones, 19 duplicated lines (0.81%) |
| Android Lint (diagnostic) | `bash scripts/check_android_lint.sh` → `ANDROID_LINT_CHECK=PASS` | `productionDebug` · 0 fatal findings, 0 errors, 2 warnings |
| Combined | `bash scripts/quality_flutter.sh` → `FLUTTER_QUALITY_GATE=PASS` | Blocking in Woodpecker |

The architecture gate was validated with deliberate source violations that returned `ARCHITECTURE_CHECK=FAIL` and exit code `1`. The PR-required Woodpecker check was also validated with a real **PASS → FAIL → PASS** cycle: an intentional `ARCH001` violation blocked merge in Gitea, and its removal restored eligibility. The temporary probe is not present in the final `main` tree.

The checker is a **source import/export boundary gate**; it is not a substitute for domain unit tests, integration tests, dependency scanning or end-to-end validation.

### Secret scanning

Run `sh scripts/check_secrets.sh` at the root of a full checkout with Git and [Gitleaks 8.30.1](https://github.com/gitleaks/gitleaks/releases/tag/v8.30.1) on PATH. Woodpecker runs this step before Flutter in the [test workflow](.woodpecker/test.yml), using a digest-pinned image without release credentials. Run it before building locally to avoid scanning build output.

The gate scans the working tree and the full ancestry of the checked-out HEAD, including merge diffs. Unrelated branches are outside this scope. Shallow history, a wrong scanner version, execution errors and findings fail the step. Only the reachable commit count and fixed status messages are logged. Never attach raw output, matching text or reports to a PR.

Before scanning history, the gate runs the same Git log command with external diffs and text conversion disabled. A failed command or any Git diagnostic on stderr stops the gate. [Gitleaks 8.30.1 can return success after a Git error](https://github.com/gitleaks/gitleaks/issues/2129). Both scans must produce a clean summary with only informational records. The history scan must also report a positive commit count. Commits without additions may be absent from this count. The gate checks the pinned output format and removes its private temporary log on exit.

These checks cannot prove every byte was scanned. Bundled exclusions apply, symbolic links are not followed and nested archives are not unpacked. Review the output checks before changing scanner versions.

The initial scan required no exceptions. Use the bundled rules. Inline allow comments are ignored and local configuration or ignore files are rejected. Investigate findings privately. Revoke and rotate exposed credentials immediately. Removing a file leaves earlier commits detectable. Prefer replacing false-positive examples with generated test data. Any exception requires separate review, a documented reason, the exact historical fingerprint or narrowly scoped fixture, and a test proving new occurrences still fail.

To verify recovery in a disposable clean checkout, run the gate, then create a new untracked file with the following command. Expect `TREE_finding`. Move the file outside the checkout and run again for `GITLEAKS_CHECK=PASS`. Never commit the probe.

```sh
printf 'github_token = "ghp_%s%s"\n' 'Q7xB2qV9mL4nR8aZ6k' 'F2pT8cY3hJ7vS5dG4w' > aft5-probe.txt
```

### Dart and Flutter SAST

From a clean checkout with the pinned Dart SDK on PATH, use the [official Opengrep 2.1.0 release](https://github.com/opengrep/opengrep/releases/tag/v2.1.0). Verify the platform binary against its release SHA-256 before running it. The [workflow](.woodpecker/test.yml) verifies the Linux x86 binary between Gitleaks and Flutter.

```sh
export OPENGREP_BIN=/absolute/path/to/opengrep
sh scripts/check_sast.sh
sh scripts/test_sast.sh
```

The initial macOS baseline was **19 tracked Dart files, 2 generated files excluded, 5 rules, 0 findings**. The [validator](scripts/validate_sast.dart) compares the actual file list with Git on every run. It includes `lib`, `test` and `tool` because tests and development utilities also execute in CI. Only `*.g.dart`, `*.config.dart` and `*.freezed.dart` are excluded. Run from a clean tree so local files do not change the scope.

The [rules](.opengrep.yml) check permissive TLS callbacks, MD5/SHA-1, literal HTTP URLs passed to `Uri.parse`, shell execution and unrestricted WebView JavaScript. The HTTP rule allows exact loopback hosts `localhost` and `127.0.0.1` for local development. Review production endpoints separately. These patterns do not cover every API or dynamically constructed value.

Each run checks 11 expected findings and safe examples before scanning the project. Any finding (including warnings), invalid report, analysis error, skipped rule or scope mismatch blocks the script. Inline suppressions are disabled. Investigate code and reports privately. Document and independently review any narrowly scoped exception with a regression test. The regression script exercises failure and recovery in a disposable repository. Woodpecker verified blocking and recovery in AFT-6.

### Dependency and container scanning (Trivy)

From a clean checkout with the pinned Dart SDK on PATH, use the [official Trivy 0.77.0 release](https://github.com/aquasecurity/trivy/releases/tag/v0.77.0). Verify the platform archive against its release SHA-256 before running it. The [workflow](.woodpecker/test.yml) verifies the Linux x86-64 archive between SAST and Flutter quality and runs the gate inside the quality image.

```sh
export TRIVY_BIN=/absolute/path/to/trivy
sh scripts/check_trivy.sh
sh scripts/test_trivy.sh
```

The gate scans the entire `pubspec.lock`, including development dependencies. The [validator](scripts/validate_trivy.dart) compares package names and versions with the lockfile. It rejects malformed reports, unexpected severity labels and scope mismatches. The initial local scan on 2026-12-18 covered 79 packages and reported zero vulnerabilities.

**HIGH and CRITICAL findings block** unless an exact upstream exception appears in the [reviewed baseline](security/trivy-baseline.json). MEDIUM, LOW and UNKNOWN are diagnostic. The gate uses an empty configuration and ignore file and isolates scanner settings from environment filters. Keep raw reports private.

Use baseline schema version 1 with a `reviewedAt` date and a `findings` array. Each exception requires `vulnerabilityID`, `package`, `version`, `severity` (HIGH or CRITICAL), a nonempty `reason` explaining the upstream risk and a `reviewedAt` date. Use YYYY-MM-DD for both dates. Review changes independently. Duplicate and stale entries fail validation. A severity change requires a fresh review.

The [regression script](scripts/test_trivy.sh) checks that a vulnerable fixture still blocks with local suppressions present. Fixed JSON cases cover baseline acceptance, escalation, stale exceptions, diagnostics and malformed reports independently of advisory updates. Woodpecker runs #26–28 confirmed that the gate passed, blocked the vulnerable fixture and passed again after restoration.

**Container scope.** A diagnostic scan of the [quality Dockerfile](ci/docker/flutter-quality/Dockerfile) reported DS-0002 (HIGH, runs as root) and DS-0026 (LOW, missing `HEALTHCHECK`). The image assessment is complete. AFT-19 tracks hardening separately from the blocking Dart dependency gate. On an authorized host with the local image, run the following commands in a private session with the verified binary.

```bash
docker image inspect --format '{{.Id}}' app-flutter-ci:3.47.6-v1
"$TRIVY_BIN" image --image-src docker --scanners vuln --format json --list-all-pkgs app-flutter-ci:3.47.6-v1
"$TRIVY_BIN" --version
```

Record the image ID, database timestamp, package coverage, severity counts, applicability and remediation decisions privately. Keep image changes separate. Gitleaks remains the primary secret scanner.

### Local quality diagnostics (AFT-8)

AFT-8 established the macOS baselines below. All **32 regression cases passed** locally, with 16 cases for each diagnostic. These scripts run independently of the Flutter test suite and the required Woodpecker workflow.

Both scripts use the Python 3 standard library to validate reports. `PASS` confirms a successful measurement even when findings are present. Android Lint reports `SKIP` when the required Android toolchain is unavailable. Invalid reports and execution failures produce `FAIL`.

#### Duplication (jscpd)

```sh
bash scripts/check_duplication.sh
bash scripts/test_duplication.sh
```

`scripts/check_duplication.sh` measures duplication in the authored Dart code (`lib`, `test` and `tool`) with a pinned jscpd 5.4.4. The engine comes from `JSCPD_BIN`, from `jscpd` on PATH (must report the pinned version), or from `npx` (Node.js ≥ 18; the first run downloads the pinned package). The scanner is restricted to Dart. Generated sources (`*.g.dart`, `*.config.dart`, `*.freezed.dart`) are excluded, and the run fails when the scope would be empty, so a measurement never silently proves nothing.

The duplication percentage is informational. Operational problems (missing or wrong-version engine, empty scope, engine errors) fail with a fixed reason. The JSON report contains code fragments, so it stays private and ephemeral; set `JSCPD_REPORT_DIR` to preserve a copy, and the script refuses relative paths and repository paths for it.

The initial measurement on macOS on 2026-12-18 covered **17 sources and 2357 lines** and reported **2 clones (19 duplicated lines, 0.81%)**; both clones are inside `tool/configure_app.dart`. The repeated iOS project file checks are acceptable boilerplate. The shared bundle identifier pattern is a candidate for extraction when the configuration logic changes. Neither warrants a percentage target. The [regression script](scripts/test_duplication.sh) verifies in a disposable repository that injected clones are measured, generated-file duplication is excluded, and the operational failure paths return their fixed reasons.

Any future blocking threshold requires a separate review of the measured baseline and the classified findings.

#### Android Lint

```sh
bash scripts/check_android_lint.sh
bash scripts/test_android_lint.sh
```

The diagnostic runs `:app:lintProductionDebug` through the Gradle wrapper with `--no-daemon`. Coverage is limited to `productionDebug`. A temporary Gradle init script disables `abortOnError` for this invocation only. Findings of all severities remain visible. A nonzero Gradle exit always fails the diagnostic, even if Gradle wrote a report.

Java resolves from `JAVA_HOME`, macOS `java_home` or Android Studio JBR. Set `ANDROID_HOME` or `ANDROID_SDK_ROOT`, or provide `sdk.dir` in `android/local.properties`. Run a Flutter Android build once to generate the local properties and wrapper files. Missing Java, SDK, properties or wrapper script produces `ANDROID_LINT_CHECK=SKIP` with a reason.

The script clears the previous production debug XML before running. Missing, empty or malformed reports and unknown severities fail validation. Keep reports in the ignored build directory private. The [regression tests](scripts/test_android_lint.sh) simulate the wrapper to check findings, execution failures, stale reports, invalid XML and recovery.

The initial macOS run on 2026-12-18 (JBR 25.0.4, Gradle 9.3.1, lint 9.1.0) reported **0 errors and 2 warnings**.

| Finding | Classification and follow-up |
| --- | --- |
| `AndroidGradlePluginVersion` | Tooling advisory. Review the pinned Gradle version during a toolchain update. |
| `ObsoleteSdkInt` | Actionable. With minSdk 24, consolidate `drawable-v21` into `drawable` after verifying the splash screen in light and dark modes. Preserve the active `?android:colorBackground` value. |

In a disposable copy, a translation without a default resource triggered `ExtraTranslation` (fatal) and `UnusedResources` (warning). The diagnostic completed successfully and returned to the two-warning baseline after removal.

Introducing a blocking Android Lint check in CI would require a separate review of the rules and the Android build environment.

### Line coverage

Run `bash scripts/quality_flutter.sh` from the repository root on macOS, Linux or Windows (Git Bash). The script removes the previous LCOV file, runs the test suite once and checks the fresh report. Missing, empty or inconsistent line reports fail the gate. Flutter writes `coverage/lcov.info`. The [checker](tool/check_coverage.dart) validates Flutter line records and compares the report with all Dart files under `lib/`. Tests and tooling are outside the application scope. Generated MobX, Injectable and Freezed outputs (`*.g.dart`, `*.config.dart`, `*.freezed.dart`) are excluded from authored totals.

The macOS baseline at `26c1fd5` used Flutter 3.47.6 and Dart 3.13.5. Two runs of the 44 original tests produced identical LCOV files. Raw coverage was 51/54 lines. Six of nine authored files appeared, with 37/37 reported lines hit. This 100% applies only to reported authored lines. Application-wide coverage remains unknown. The checker lists missing files separately because LCOV provides no executable line count for them. Here they were the entry point, bootstrap wiring and the export-only Home library.

The original behavior baseline covered 6/6 lines in `AppEnvironment` and `ThemeViewModel`. The current gate requires at least one executed line in each of those files and in `objectbox_theme_preferences.dart`, `app_config.dart`, `app_router.dart`, the note model, mapper, repository and ViewModel. Widgets, theme definitions and dependency wiring remain diagnostic. When adding Domain rules, repositories, mappers or ViewModels, review the explicit `behavior` set and add relevant paths and tests together. New files outside the set are diagnostic only. Branch coverage remains experimental.

To test a candidate minimum locally, run `dart run tool/check_coverage.dart 90`. The optional decimal integer percentage (0–100) applies to combined behavior lines before rounding. To verify the per-file check in a disposable copy, set every `DA` hit count and the `LH` total for `app_environment.dart` to zero in `coverage/lcov.info`. Run `dart run tool/check_coverage.dart` and expect a missing or untested behavior error. Regenerate coverage and confirm the check passes. Run `flutter test test/tool/coverage_test.dart` to verify the weighted percentage boundary. The shared script sets no percentage until representative features provide a baseline.

### Planned Additional Coverage

```text
Business coverage thresholds after real feature baselines
Patrol Android and iOS E2E
Build/release smoke tests and signing checks
```

Quality gates are added incrementally: measure findings, correct them, prove positive and negative behaviors, and only then make checks mandatory. Avoid artificially aiming for 100% coverage or zero duplication.

---

## ⚙️ CI/CD

Woodpecker runs quality checks for pull requests targeting `main`, pushes to `main` and qualifying manual runs. Gitea is the writable origin and GitHub is the public mirror. For each PR, verify **`ci/woodpecker/pr/test`** against the latest head commit. The protected `main` branch blocks direct and force pushes. The development process also requires independent review, one valid human approval and merge by the project owner. PR #25 demonstrated the required CI check, human approval and owner merge.

The [quality image](ci/docker/flutter-quality/Dockerfile) uses Ubuntu 24.04 and a pinned Flutter 3.47.6 revision with Dart 3.13.5. It runs [the quality script](scripts/quality_flutter.sh) without Android SDK/NDK, signing or publishing credentials. PR #5 demonstrated merge blocking and recovery with an intentional architecture violation and its removal (merge `ced1947`).

The runner preparation workflow is separate from the required quality job. The quality job runs on Linux/amd64 using the dedicated, locally available `app-flutter-ci:3.47.6-v1` image (`pull: false`); provision that image on the appropriate runner before enabling the workflow. Runner preparation is not a substitute for the required quality status. Future iOS-specific builds and releases will use macOS, not the routine Linux quality executor.

**For forks**, review the workflows before enabling CI. Provide your own runners and quality image, adapt environment-specific prerequisites and configure branch protection on your origin. Keep signing keys and release credentials out of PR jobs. Mobile build pipelines, E2E and signed distribution remain planned.

---

## 📐 Project Guidelines

- Keep the README honest: distinguish **validated**, **implemented** and **planned** behavior.
- Treat Gitea as the writable source of truth and GitHub as a mirror; develop through protected-branch PRs.
- Preserve the `main` required quality context; do not bypass failed checks to merge changes.
- Use the feature's public API for cross-feature imports. Keep Domain independent of Data, Presentation and infrastructure.
- Keep GetIt confined to the application composition root; use constructor injection and explicit UI parameters.
- Keep MobX in presentation/UI state. Do not introduce MobX, ObjectBox or platform APIs into Domain models.
- Keep generated files versioned; regenerate when relevant generator inputs change and review the output.
- Create layers and shared abstractions only for real behavior; avoid artificial coverage or duplication targets.
- Put no client-side secrets in Dart defines, source files, binary assets or ObjectBox. Keep signing/publishing secrets outside PR checks.
- Validate quality/security changes incrementally, including negative tests before making gates blocking.
- Review the [development guide](AGENTS.md) before contributing. Document changes to behavior and keep operational details in the project's own Wiki.

---

## 📚 Related Projects

- [Brunno13/app-react-native](https://github.com/Brunno13/app-react-native) — feature isolation, architecture boundaries, security gates, E2E, and React Native CI/CD reference.
- [Brunno13/app-kmp](https://github.com/Brunno13/app-kmp) — MVVM, Presentation/Domain/Data, constructor injection, business coverage, and KMP CI/CD reference.
- [Brunno13/api-quarkus](https://github.com/Brunno13/api-quarkus) — reference backend for authentication, sessions, profile and catalog features.

---
This repository is intended to remain a reusable Flutter foundation and evolve incrementally as architecture, platform integrations, and quality gates are validated in real code.
