# Flutter template

A cloneable Android and iOS starter using Flutter 3.44.0 and Dart 3.12.0 with dev, UAT and prod flavors. The [Flutter architecture guide](docs/flutter_architecture_guide.md) governs new projects. See [template-specific architecture and adoption requirements](docs/flutter_template_architecture_guide.md).

## Start a project

1. Pick modules, sign-in method, supported operating systems and security owner. Complete the project facts, threat model and backend agreements in the architecture guide.
2. Replace app IDs, app names, icons and splash colors. Configure separate development, test and production servers and Firebase projects.
3. Copy `config.json.example` to `config_dev.json`, `config_uat.json` and `config_prod.json`. Set `app_env` and `base_url` for each flavor. Set `third_party_base_url` only when the app calls a trusted external API; an empty value disables third-party requests. Keep real config files out of git. Auth endpoint paths are in `AuthRepoImpl` and can be changed there when a backend requires different routes.
4. Configure Firebase using the per-flavor example files under `android/app/src` and `ios/config`. Configure production signing outside git. Copy `.gitlab/CODEOWNERS.example` to `.gitlab/CODEOWNERS` and replace the reviewer group with the actual security owners.
5. Run the commands below.

```sh
flutter pub get --enforce-lockfile
dart run build_runner build
flutter gen-l10n
flutter run --flavor dev -t lib/main_dev.dart --dart-define-from-file=config_dev.json
```

Configuration uses the same `--dart-define-from-file` pattern as SEWA. Flutter
loads each JSON file at build time through `String.fromEnvironment`; it is not
downloaded or decrypted at runtime. Config values are extractable from the app
binary, so only put public client settings there. Never place passwords, private
keys, or server credentials in these files. Use Firebase's per-flavor platform
configuration for Firebase client settings.

For a new checkout, copy the example and edit each flavor's values:

```sh
cp config.json.example config_dev.json
cp config.json.example config_uat.json
cp config.json.example config_prod.json
```

Always pair the flavor, entry point and matching config file:

```sh
flutter run --flavor dev -t lib/main_dev.dart --dart-define-from-file=config_dev.json
flutter run --flavor uat -t lib/main_uat.dart --dart-define-from-file=config_uat.json
flutter run --flavor prod -t lib/main_prod.dart --dart-define-from-file=config_prod.json
flutter build appbundle --release --flavor prod -t lib/main_prod.dart --dart-define-from-file=config_prod.json
```

## Structure

- `lib/app/` holds bootstrap, router and dependency composition.
- `lib/core/` holds shared services, typed failures, session storage, networking and shared widgets.
- `lib/features/<feature>/` holds domain interfaces/entities, data implementations and presentation. Import another feature through its public file.
- `packages/slds_flutter/` holds the shared [design system](docs/design_system.md).
- `test/architecture/` enforces boundaries and file size.

Use constructor injection. API repositories forward `FutureResult<JsonMap>` (`Either<Failure, JsonMap>`) from the network service. Blocs and cubits use `ApiService` or an explicit result fold to parse responses and emit typed states. Use localized failure codes in presentation and never log tokens or personal information.

App-wide state managers are registered as Injectable lazy singletons and exposed
above `MaterialApp.router` through [GlobalBlocProvider](lib/app/global_bloc_provider.dart),
following the SEWA pattern. Screens use `context.read` to access these shared
instances. `BlocProvider.value` leaves closing to GetIt because GetIt owns the
instances. New cross-route state managers belong in this provider list; state
that only belongs to a short feature flow can stay route-scoped. Any global
state that contains user data must clear on sign-out and reject replies from an
older session.

Auth endpoint calls live in `AuthRepoImpl`. `AuthSessionService` parses refresh
responses, updates the secure session, and clears local state during logout.
The token interceptor decides when to refresh and calls the session handler
connected during app startup; `NetworkServiceImpl` supplies the HTTP transport.

Secure-storage operations are serialized. On iOS, Keychain items are local to
the device and migrated to `first_unlock_this_device` settings on foreground
startup. Session and Hive-key reads distinguish missing values from storage
errors, so a temporary storage failure cannot be treated as an empty session
or cause a replacement Hive encryption key to be generated. Session cleanup
invalidates in-memory access first and clears related persisted state.

The template runs best-effort device-integrity probes on Android and iOS at
launch and when the app resumes. `DeviceIntegrityLogger` logs detected signal
names and check failures only. It never blocks startup, sign-in, navigation or
API requests, and it does not send results to a server. The checks cover the
plugin's root/jailbreak, emulator, debugger, developer-mode, external-storage
and common instrumentation signals. They are heuristic and can produce false
positives; the package asks adopters to validate results on physical devices.
This is not a complete RASP or a server-verifiable integrity attestation.
Adopting apps must define their own policy and connect it to the central route
guard only after security-owner review.

### Networking and images

`NetworkService.apiRequest` uses `api_request_handler`, accepts `RequestMethod`, `JsonMap` query parameters and JSON or multipart form bodies, and returns `FutureResult<JsonMap>` with the response body under `data`, following the SEWA implementation pattern. Access is authenticated by default. Use `requiresAuth: false` for public endpoints such as sign-in. Third-party requests use `isThirdParty: true` and can only target the optional `third_party_base_url` origin from the active config. They never receive the app session token. The request policy applies HTTPS/origin checks, disabled redirects, a 20-second deadline and a 25 MiB response limit to both clients.

```dart
FutureResult<JsonMap> getProfile() => _network.apiRequest(
  endpoint: 'auth/me',
);

FutureResult<JsonMap> getExternalDirectory() => _network.apiRequest(
  endpoint: 'directory/people',
  requiresAuth: false,
  isThirdParty: true,
);

// In ProfileBloc:
final result = await ApiService.fetchNormalData<ProfileModel>(
  apiCall: _profiles.getProfile,
  fromJson: ProfileModel.fromJson,
  previousData: state.detailState.data,
);
if (!emit.isDone) emit(state.copyWith(detailState: result));
```

`AppNetworkImage` uses `cached_network_image` with a bounded public-image cache and the shared HTTPS transport. Supply only public images on the configured API origin.

### Notifications

Firebase Messaging and local notifications are initialized during app startup.
Foreground pushes are shown locally, and notification taps are accepted only
when their `route` value exactly matches a template route. Navigation uses the
central GoRouter, so its sign-in guard still applies. Silent pushes are ignored
by the generic template; add project-specific refresh behavior only when it
does not perform an action. Keep notification text safe for lock-screen display.

Example FCM data for a normal push:

```json
{
  "notificationType": "PUSH",
  "route": "/history-screen",
  "title": "Your history is ready",
  "body": "Open the app to review it"
}
```

Allowed routes are `/dashboard`, `/home-screen`, `/history-screen` and
`/profile-screen`. Unknown or malformed targets are ignored. A silent push uses
`"notificationType": "SILENT_PUSH"` and never navigates or triggers an action.

```sh
node generate_feature.js notes
node generate_feature.js help --screen-only
dart format lib test integration_test
flutter analyze
flutter test --coverage
```

See [testing](docs/testing.md) for local and device test commands. CI enforces the committed lockfile, analysis, formatting and tests. Use `bash scripts/release.sh android` or `bash scripts/release.sh ios` from a clean tagged checkout with `config_prod.json` and platform signing configured. Keep symbol artifacts for crash deobfuscation.
