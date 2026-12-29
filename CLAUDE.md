# Flutter template instructions

Follow [docs/flutter_architecture_guide.md](docs/flutter_architecture_guide.md) on every change. It contains the required rule IDs and the security change approval process. [README.md](README.md) explains how to use this template.

Before editing UI, read "Build screens" in the README and the parts of [the component guide](packages/slds_flutter/USAGE_GUIDE.md) you need. Use SLDS components and tokens, localize user-facing text, and follow the accessibility requirements. Read section 18 of the guide and "Test" in the README before changing logic or tests.

Write documentation as instructions for people using the template. Don't add status reports, test counts or change history to it.

Flutter 3.44.0 / Dart 3.12.0. Entry points are `lib/main_dev.dart`, `lib/main_uat.dart` and `lib/main_prod.dart`.

Use `config_<flavor>.json` with `--dart-define-from-file` for app configuration. Start from the tracked `.json.example` files. These values are compiled into the app and cannot safely hold secrets. Keep per-developer JSON files out of git.

There is no `.env` configuration or fallback path. Keep API origins in the flavor JSON files and Firebase client configuration in the flavor-specific Android/iOS files. Do not put passwords, private keys or server credentials in either configuration source.

Use constructor injection in features and services. Repositories decode API responses into models with `ResponseDecoder` and return domain entities as `FutureResult<T>`; raw JSON stays in `data/`. Bloc/cubit handlers own failure handling and typed state transitions through `ApiService` or an explicit fold. Keep `domain/` and `data/` flat, as in the guide's `notes` example. Keep storage mutations behind domain interfaces. Resolve get_it only in `lib/app/`. Regenerate DI using `dart run build_runner build`, and localization with `flutter gen-l10n`. Commit generated code and the lockfile.

App-wide blocs and cubits use the `GlobalBlocProvider` pattern in `lib/app/`, with GetIt-owned lazy singletons exposed by `BlocProvider.value`. Clear user data on sign-out and reject late responses from older sessions. Keep truly short-lived flow state route-scoped.

Secure storage serializes reads, writes, deletion and migration. iOS Keychain entries use non-synchronizable `first_unlock_this_device` settings. The foreground startup migration re-saves existing entries once; session and Hive-key reads must preserve storage errors instead of treating them as missing data. `readSecureDataOrThrow` is available through `SecureStorageReadFailureAware` for those cases.

`AuthRepositoryImpl` owns login, refresh and logout HTTP calls. `AuthSessionService` validates and persists session responses; the token interceptor decides when to refresh and invokes the session handler. If the server can't be reached at launch, the stored session opens the app unconfirmed: no token is sent until a refresh succeeds, and a refusal signs the user out. `NetworkServiceImpl` owns transport setup and API dispatch, not endpoint behavior. Repositories decode API results; blocs/cubits or feature services handle them.

Firebase starts in the background and must never delay or stop startup. Notification permission is asked after sign-in, not at launch. `AppLogger.error` reaches Crashlytics in release builds, so use it only for unexpected failures and never put personal data in it. Notification targets must match an allowlisted route and still pass through the GoRouter guard. Silent notifications are ignored by the generic template. `DeviceIntegrityService` checks the device at launch and on resume. A changed app blocks everyone; an unsafe device blocks signed-in users, and warns others, who may continue but not sign in. A check that cannot run counts as unsafe. The router's `deviceGuard` runs before `routeGuard`, and `SignInSession.beginSignIn` refuses sign-in on an unsafe device. Every flavor enforces this in debug and release; only debug builds honour `allow_emulator` and `allow_rooted_device` from the config JSON. This is SEC-1 behaviour: never weaken it without approval. These checks are not server-verifiable attestation.

`ScreenProtectionPolicy` protects every screen from screenshots unless it lists the screen as open. iOS uses Swift Package Manager, so new plugins must support it.

Before review, run `dart format lib test integration_test`, `flutter analyze`, and `flutter test`. Record outstanding device, backend, security-owner and independent-review checks.
