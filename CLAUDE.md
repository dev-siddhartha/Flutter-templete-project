# Flutter template instructions

Follow [docs/flutter_architecture_guide.md](docs/flutter_architecture_guide.md) and [docs/flutter_template_architecture_guide.md](docs/flutter_template_architecture_guide.md) on every change. The shared guide contains the required rule IDs and the security change approval process.

Before editing UI, read [docs/design_system.md](docs/design_system.md). Use SLDS components and tokens, localize user-facing text, and follow the accessibility requirements. Read [docs/testing.md](docs/testing.md) before changing logic or tests.

Flutter 3.44.0 / Dart 3.12.0. Entry points are `lib/main_dev.dart`, `lib/main_uat.dart` and `lib/main_prod.dart`.

Use `config_<flavor>.json` with `--dart-define-from-file` for app configuration, following the SEWA pattern. Start from the tracked `.json.example` files. These values are compiled into the app and cannot safely hold secrets. Keep per-developer JSON files out of git.

There is no `.env` configuration or fallback path. Keep API origins in the flavor JSON files and Firebase client configuration in the flavor-specific Android/iOS files. Do not put passwords, private keys or server credentials in either configuration source.

Use constructor injection in features and services. API repositories directly forward `FutureResult<JsonMap>` from `NetworkService`. Bloc/cubit handlers own response decoding, failure handling and typed state transitions through `ApiService` or an explicit fold. Keep storage mutations behind domain interfaces. Resolve get_it only in `lib/app/`. Regenerate DI using `dart run build_runner build`, and localization with `flutter gen-l10n`. Commit generated code and the lockfile.

App-wide blocs and cubits use the `GlobalBlocProvider` pattern in `lib/app/`, with GetIt-owned lazy singletons exposed by `BlocProvider.value`. Clear user data on sign-out and reject late responses from older sessions. Keep truly short-lived flow state route-scoped.

Secure storage serializes reads, writes, deletion and migration. iOS Keychain entries use non-synchronizable `first_unlock_this_device` settings. The foreground startup migration re-saves existing entries once; session and Hive-key reads must preserve storage errors instead of treating them as missing data. `readSecureDataOrThrow` is available through `SecureStorageReadFailureAware` for those cases.

`AuthRepoImpl` owns login, refresh and logout HTTP calls. `AuthSessionService` validates and persists session responses; the token interceptor decides when to refresh and invokes the session handler. `NetworkServiceImpl` owns transport setup and API dispatch, not endpoint behavior. Repositories forward API results; blocs/cubits or feature services decode and handle them.

Firebase Messaging and local notifications are initialized during startup. Notification targets must match an allowlisted route and still pass through the GoRouter guard. Silent notifications are ignored by the generic template. `DeviceIntegrityLogger` runs best-effort Android/iOS integrity probes at launch and on throttled resume, logging signal names and failures only. It does not block or report results remotely. These heuristic checks are not a complete RASP implementation or server-verifiable attestation. Adopting apps must define project policy and connect it to route guards only after security-owner review.

Before review, run `dart format lib test integration_test`, `flutter analyze`, and `flutter test`. Follow the testing requirements in `docs/testing.md`, and record outstanding device, backend, security-owner and independent-review checks.
