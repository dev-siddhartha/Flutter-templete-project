# Changes from `origin/main`

## Comparison scope

This report compares the current `enhc/arch-guide` checkout with `origin/main` at `c3c61cca2f6c0862f0826537cce6145c1feafb94`. `HEAD` currently points to that same commit, so the implementation described here is in the worktree and has not been committed on this branch yet. The tracked worktree diff contains 119 changed paths (about 2,916 insertions and 3,622 deletions), plus new untracked source, test, platform and script files. The report covers both sets of changes.

The implementation uses `docs/flutter_architecture_guide.md` version 3.5 and the template adoption notes in `docs/flutter_template_architecture_guide.md`. Some guide requirements need a real backend, production credentials, independent review or physical-device testing. Those are identified as outstanding instead of being described as complete.

## Summary

The old template was reorganized into an app-composition layer, explicit feature boundaries and shared core services. Runtime setup, dependency injection and routing now have one home under `lib/app/`. API calls use `api_request_handler` and a typed `Either<Failure, JsonMap>` boundary. Login and session state use secure token storage and guarded session transitions. A central route guard and the SEWA-style `GlobalBlocProvider` expose the shared state managers. Build configuration moved away from dotenv files to per-flavor JSON passed through Dart defines. Android, iOS, CI, editor tasks, scripts, documentation and tests were updated to support those conventions.

## Architecture and dependency composition

### App startup and ownership

- Replaced the former `entry_point.dart` / `main_screen.dart` startup arrangement with `lib/app/entry_point.dart`, `lib/app/app.dart` and flavor-specific entry files (`main_dev.dart`, `main_uat.dart`, `main_prod.dart`). Startup initializes Flutter, logging, dependency injection, encrypted local storage, networking, session restoration, Firebase, theme and locale before mounting the app.
- A startup failure now produces a localized retry screen. Environment/flavor mismatch and failed restoration of an existing session stop normal startup instead of silently continuing with an invalid state.
- Moved generated Injectable/GetIt registration into `lib/app/di/`. The generated registrations include the new session, network, repositories, image repository and state managers.
- Removed service-locator calls from feature presentation. GetIt is used at the composition root; feature code receives dependencies through constructors and widgets access shared state with `context.read`.

### Global state managers

- Added `lib/app/global_bloc_provider.dart`. `MyApp` places `ThemeCubit`, `LanguageCubit`, `LoginBloc`, `AuthCubit`, `ProfileBloc` and `BottomNavCubit` above `MaterialApp.router` using `BlocProvider.value` and their GetIt-owned lazy-singleton instances.
- This supports a state manager being read from multiple routes while leaving lifetime ownership with GetIt. The blocs and cubits are not closed by route navigation.
- `LoginBloc` resets its previous result when the login route is mounted and accepts a later login after a prior success. Form controllers remain owned by the login screen and the password is cleared when that screen is disposed.
- `ProfileBloc` subscribes to session changes, clears profile data on sign-out and rejects profile results that complete after a session change. `BottomNavCubit` resets navigation state on sign-out and removes its listener when closed.

### Routing and feature boundaries

- Added a central `go_router` configuration under `lib/app/router/route_config.dart`. The default is protected; login is the explicit public route. Signed-out users are sent to login, and signed-in users are redirected away from login and the initial placeholder route.
- Routes no longer construct feature blocs locally. The dashboard and profile screens dispatch profile loading through the globally provided `ProfileBloc`.
- Added public feature entry files for auth, dashboard, history, home and profile. Cross-feature access is intended to go through these files.
- Removed empty repository/domain layers for presentation-only dashboard, history and home screens. This keeps the feature shape aligned with the architecture guide without retaining pass-through classes that have no domain behavior.
- Added `test/architecture/architecture_test.dart` to check import direction, public feature imports, layer boundaries, service-locator placement, cycles and source file size.

## Networking and API response flow

- Reworked `NetworkService` and `NetworkServiceImpl` around the `api_request_handler` package. Requests use its `RequestMethod`, accept `JsonMap` parameters, and return `FutureResult<JsonMap>` (`Either<Failure, JsonMap>`). The standard network boundary returns the JSON response envelope.
- Repository implementations forward the network result. They no longer decide the success/failure side or decode feature models. A bloc or cubit passes the repository method to `ApiService`, decodes the domain model, and emits a typed state. This follows the SEWA response-handling pattern and keeps presentation state transitions with the state manager.
- Added an explicit `JsonMap` alias and updated shared type definitions, API helpers and model parsing to use consistent JSON types.
- Moved login, refresh and logout endpoint calls into `AuthRepoImpl`. `AuthSessionServiceImpl` now owns refresh-token validation/storage and local logout cleanup. The token interceptor still chooses when refresh runs, but calls the injected session handler instead of owning endpoint paths or token persistence. Startup wires that handler before session restore.
- `AuthCubit` now emits typed loading/success/failure states for logout, allowing the profile UI to show a localized failure while local sign-out remains fail-closed.
- Added `ApiRequestDeadline` and `RequestPolicyInterceptor` for cancellable total request deadlines, allowed-origin/HTTPS checks and response size limits. After this follow-up, the limit is 25 MiB and an optional isolated third-party client may use only the configured secondary HTTPS origin; that client has no app-token interceptor. Redirects are disabled and request failures are mapped to stable `FailureCode` values rather than exposing arbitrary transport or server text.
- Updated the auth interceptor for session-generation checks, token injection, single-flight refresh and a single eligible GET retry. Mutating requests are not automatically replayed. Responses from an old or cancelled session are rejected.
- Kept the existing good data in normal and paginated state when a refresh or decode fails. Pagination state and parsing preserve API page metadata.
- Removed the old auth service/token model path in favor of the current network and session abstractions.

## Session, authentication and data protection

- Added `SessionStore`, `SessionTokens` and `SignInSession` abstractions. Session decisions use validated in-memory token state, expiry and a monotonically changing generation; a persisted `isLoggedIn` Boolean no longer grants access.
- The session record is persisted with secure storage. Startup validates/restores it before routes admit the user. Legacy access/refresh token keys and profile/login preference keys are removed during migration/cleanup.
- Sign-out invalidates the active generation first, clears secure session records and user-scoped caches, and notifies shared state. Cleanup attempts all registered stores and reports incomplete cleanup without logging token values.
- Updated login and auth state handling to use stable failure codes and avoid exposing raw server errors. Login controls, validation and localized feedback were revised. Session races, repeated submissions and late responses have targeted tests.
- Updated logger, storage adapters, Firebase and device-info handling to reduce unsafe values and align the shared interfaces with the new failure and dependency patterns.

## Runtime configuration and flavors

- Removed `.env.example`, dotenv dependency/configuration and environment-file fallback behavior. Environment selection now uses `config_dev.json`, `config_uat.json` and `config_prod.json` supplied using `--dart-define-from-file`. The README documents the expected example-file naming and setup; actual config files are checkout-local and ignored by Git.
- `EnvironmentConfig` validates the flavor and HTTPS base URL and fails closed on invalid or mismatched settings. Refresh and logout routes are shared code constants in `NetworkServiceImpl`, not per-flavor JSON values. JSON values are compiled into the app and are public client configuration, not a secure secret store.
- Updated VS Code launch/tasks, README commands, test instructions, CI and release scripts to pair each flavor with its matching Dart entry point and JSON file.
- Added a UAT flavor configuration to Android and iOS, distinct app identifiers and Firebase example configuration files. Android Gradle, manifests, iOS schemes/project settings and Podfile were updated to build the flavors.
- Added/updated Gradle wrapper distribution checksum metadata and platform security configuration. Production release tasks require production config and signing material and retain obfuscation symbol files.

## Images, UI, localization and design system

- Added `PublicImageRepository` and a bounded cache manager used by `AppNetworkImage` and `cached_network_image`. Image downloads use the shared network policy, permit only the configured public HTTPS origin and enforce cache lifetime/count and response constraints. This template path is for public images; authenticated private media needs a separate explicit design.
- Updated shared widgets, theme tokens, pagination components, navigation, toast handling and utility extensions to match the newer Flutter APIs and current app composition.
- Updated generated and source localization files for English, Arabic and Nepali, including localized auth and startup feedback. `auto_localize.dart` was adjusted to the current localization workflow.
- Updated the SLDS input component and accessibility tests, including rendered contrast checks and golden baselines for component geometry.

## Tooling, CI and release workflow

- Tightened `analysis_options.yaml` and revised pre-commit checks.
- Reworked GitLab CI around locked dependency resolution, formatting, analysis, architecture/unit/widget tests and security/dependency inventory jobs.
- Updated feature generation in `generate_feature.js` to create the current feature structure and public entry file.
- Added `scripts/release.sh` for tagged, clean-checkout Android/iOS production builds. It checks the expected Flutter version, production config, lockfile, format, analysis and tests before building with obfuscation and split debug information.
- Updated `.gitignore`, VS Code tasks, README, `CLAUDE.md`, design-system notes and testing documentation so the workflow matches the implementation.

## Tests added or expanded

- Architecture boundary tests cover import rules, repository/service location, layer separation, cycles and size limits.
- Routing tests cover public/protected route redirection and session state.
- Session tests cover stored token parsing, expiry, save/clear ordering and generation changes.
- Network/API tests cover request policy, failures, response mapping, deadlines and refresh/retry behavior.
- Auth/profile tests cover login outcomes, another login after success, route-entry reset, sign-out cleanup and rejection of late profile results.
- Widget tests cover network image behavior. SLDS accessibility tests were updated for semantics, touch/contrast behavior and geometry baselines.
- Integration test launch instructions now use the dev flavor and JSON Dart defines. Running the integration test on a real device is still a separate device-level check.

## Verification and limitations

The implementation was verified after the auth repository/service refactor: `flutter analyze` reported no issues, the full `flutter test --no-pub` suite passed all 78 tests, and the changed Dart files passed `dart format --output=none --set-exit-if-changed`.

This work does not establish production readiness by itself. The template-specific guide lists remaining work that needs the adopting project: backend agreement and live authentication/refresh/revocation checks, independent security-owner review, production signing and provisioning, Android/iOS release and upgrade checks, merged-manifest inspection, dependency/secrets scan review, real-device accessibility/performance checks and applicable privacy/product decisions. Existing coverage was recorded below the guide's target; confirm the current coverage report in the adopting project.

## Change inventory

The main added files are:

- App composition: `lib/app/app.dart`, `lib/app/entry_point.dart`, `lib/app/global_bloc_provider.dart`, `lib/app/router/route_config.dart`, `lib/app/di/`.
- Session/network/image support: `lib/core/session/`, `lib/core/services/network_service/api_request_deadline.dart`, `lib/core/services/network_service/request_policy_interceptor.dart`, `lib/core/images/`.
- Feature public files and UAT entry/configuration: `lib/features/{auth,dashboard,history,home,profile}/*.dart`, `lib/main_uat.dart`, platform UAT configuration examples.
- Verification and delivery: `test/app/`, `test/architecture/`, `test/core/`, `test/features/`, `scripts/release.sh`, `.gitlab/CODEOWNERS.example`.

Deleted legacy files include `.env.example`, the old app initialization mixin and entry/router files, the previous global provider location, the old auth service/token model, empty demo repository/domain contracts, and the old DI registration location. The new equivalents are described above.
