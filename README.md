# Flutter template

Use this to start an Android and iOS app. It needs Flutter 3.44.0 and Dart 3.12.0, and has dev, UAT and prod flavors.

This file explains how to use the template. The rules every change must follow are in the [Flutter architecture guide](docs/flutter_architecture_guide.md).

- [Start a project](#start-a-project)
- [Configure and run](#configure-and-run)
- [Where code goes](#where-code-goes)
- [Add a feature](#add-a-feature)
- [Call an API](#call-an-api)
- [Connect sign-in](#connect-sign-in)
- [Build screens](#build-screens)
- [Set the device policy](#set-the-device-policy)
- [Choose protected screens](#choose-protected-screens)
- [Send notifications](#send-notifications)
- [Test](#test)
- [Release](#release)

## Start a project

1. On the template's GitHub page, choose **Use this template**, then **Create a new repository**. This starts your project with a fresh history. Then clone your new repository:

   ```sh
   git clone <your-repository-url> acme_wallet
   cd acme_wallet
   ```

2. Rename it, then delete the script:

   ```sh
   dart run scripts/rename_app.dart acme_wallet com.acme.wallet "Acme Wallet"
   ```

3. Replace the icons and splash screen, set your Apple development team in Xcode, and translate `app_title` in `lib/l10n/`.
4. Create the config files ([below](#configure-and-run)) and separate servers for each flavor.
5. Create a Firebase project per flavor. Put its files beside the examples in `android/app/src/<flavor>/` and `ios/config/<flavor>/`.
6. Create signing keys and store them outside git.
7. Copy `.gitlab/CODEOWNERS.example` to `.github/CODEOWNERS` or `.gitlab/CODEOWNERS` and name your security owners. Require a review and passing CI before merging.
8. Create the project guide and complete the "Project start" checklist, as described in sections 20 and 21 of the architecture guide.

## Configure and run

Create one config file per flavor. Git ignores them.

```sh
cp config.json.example config_dev.json
cp config.json.example config_uat.json
cp config.json.example config_prod.json
```

| Key | Value |
|---|---|
| `app_env` | `dev`, `uat` or `prod`. It must match the flavor |
| `base_url` | HTTPS address of your API |
| `third_party_base_url` | HTTPS address of one trusted outside API, or empty |
| `android_expected_build_signature` | See [device policy](#set-the-device-policy) |
| `ios_expected_bundle_id` | See [device policy](#set-the-device-policy) |
| `allow_emulator`, `allow_rooted_device` | `true` or `false`. Only debug builds use them |

These values are built into the app and anyone can extract them. Never put a password, private key or server credential in them.

Always use the flavor, entry point and config file that belong together:

```sh
flutter pub get --enforce-lockfile
flutter run --flavor dev -t lib/main_dev.dart --dart-define-from-file=config_dev.json
flutter run --flavor uat -t lib/main_uat.dart --dart-define-from-file=config_uat.json
flutter run --flavor prod -t lib/main_prod.dart --dart-define-from-file=config_prod.json
```

To run on an emulator or simulator, set `allow_emulator` to `true` in `config_dev.json`.

iOS uses Swift Package Manager. Choose plugins that support it, and commit both `Package.resolved` files. Don't run two Flutter commands in the project at the same time: both rewrite the package links and one can fail.

## Where code goes

| Folder | Put here |
|---|---|
| `lib/app/` | Startup, router, dependency injection, app-wide blocs |
| `lib/core/` | Services and widgets that several features share |
| `lib/features/<feature>/` | One feature. Other features import only its public file |
| `packages/slds_flutter/` | The design system |
| `test/architecture/` | Tests that enforce these boundaries and the file size limit |

- Pass dependencies through constructors. Use get_it only in `lib/app/`.
- Register a bloc that several routes share as a lazy singleton and add it to `lib/app/global_bloc_provider.dart`. Create a bloc for one short flow in its route.
- Clear user data on sign-out, and ignore replies that belong to an earlier session.

After changing an injectable class or a translation, regenerate and commit the result:

```sh
dart run build_runner build
flutter gen-l10n
```

## Add a feature

```sh
node generate_feature.js notes                # with data
node generate_feature.js help --screen-only   # screens only
```

```
notes/
  notes.dart                        public file
  domain/note.dart                  what the app uses; no JSON
  domain/notes_repository.dart      interface
  data/note_model.dart              what the server sends: fromJson, toEntity
  data/notes_repository_impl.dart   request and conversion
  presentation/bloc|screens|widgets/
```

Then add the route in `lib/core/routes/route_names.dart` and `lib/app/router/route_config.dart`. New routes need sign-in, and new screens block screenshots, unless you decide otherwise.

## Call an API

Make the request in the repository. Turn the JSON into a model, and return the entity:

```dart
FutureResult<Profile> getProfile() => _network
    .apiRequest(endpoint: 'auth/me')
    .decodeObject((json) => ProfileModel.fromJson(json)?.toEntity());
```

Handle the result in the bloc. Pass `previousData` so a failed refresh keeps the last good data on screen:

```dart
final result = await ApiService.fetchNormalData<Profile>(
  apiCall: _profiles.getProfile,
  previousData: state.detailState.data,
);
if (!emit.isDone) emit(state.copyWith(detailState: result));
```

- Return `null` from `fromJson` when a field is missing or has the wrong type. The caller then gets a failure.
- Use `decodeList` for lists and `ApiService.fetchPaginatedData` for pages. Pass `refresh: true` when loading the first page again, or its rows are added a second time.
- Log an unexpected failure with `AppLogger.error`. Release builds send it to Crashlytics with the operation and error type only, so never put personal data in the operation text. Use `AppLogger.warning` for expected failures, such as being offline.
- Requests send the user's token. For a public endpoint, pass `requiresAuth: false`.
- For the outside API, pass `isThirdParty: true` and `requiresAuth: false`. It never receives the user's token.
- Show a translated message for each failure code. Never show or log server text, tokens or personal data.
- Load public images with `AppNetworkImage`. Don't use it for private images.

## Connect sign-in

Change the endpoints in `AuthRepositoryImpl` to match your backend. The example uses `auth/login`, `auth/refresh` and `auth/logout`, with the profile at `auth/me`.

Agree these with the backend team before you build on it, and write the answers down:

- Sign-in and refresh return `accessToken`, `refreshToken` and `expiresIn` in seconds, or a token that contains its expiry.
- Every refresh replaces the refresh token.
- A 401 on refresh means the session is over. The app then signs the user out.
- Sign-out ends the session on the server and unlinks the push token.

When the server can't be reached at launch, a signed-in user still enters the app. No token is sent until the server has refreshed the session, and a refusal signs the user out. So:

- Give every screen an offline state.
- Never let stored data decide access or the result of a sensitive action. The server decides.

## Build screens

Use the `slds_flutter` components and tokens. Don't use raw Material widgets, fixed colours or fixed text styles where a component or token exists.

```dart
SldsText('Account', variant: SldsTextVariant.heading2)
SldsButton(onPressed: onPressed, child: Text(l10(context).login))
Container(color: context.slds.colors.surfaceCard)
```

- Import `lib/core/utils/app_imports.dart` to get the components.
- To rebrand, edit `lib/core/constants/app_colors.dart` and `app_palette.dart`. Get themes from `AppTokenSet`, not `SldsTokenSet`.
- For a single exception, pass the component's `style`.
- To change the font, replace the files in `assets/fonts/`, then update `pubspec.yaml` and `global_theme.dart`.
- Put all text in `lib/l10n/`. Some components also take their own labels, such as "Dismiss"; pass translated text.
- `SldsButton` ignores a second tap for 500 ms. Pass `debounceDuration: Duration.zero` only when repeated taps are safe.

See the [component guide](packages/slds_flutter/USAGE_GUIDE.md) for every component and option.

## Set the device policy

The app checks the device at launch and when it returns to the foreground.

| Finding | Not signed in | Signed in |
|---|---|---|
| Rooted or jailbroken, emulator, external storage, or a check that could not run | Warning, then may continue; sign-in is refused | Blocked, may sign out |
| Changed app, injected tool, debugger, or missing security settings | Blocked | Blocked |

This applies to every flavor, in debug and release. **A build blocks every user while a setting it needs is missing:**

- **`ios_expected_bundle_id`**: the bundle ID of that flavor. Debug builds need it too.
- **`android_expected_build_signature`**: the SHA-256 of the signing certificate. Get it with `keytool -list -v -keystore <file>`. Separate several with commas. With Play App Signing, add Google's key from Play Console, App integrity. Debug builds skip this check; release and profile builds of every flavor need it.

To develop on an emulator or a rooted phone, set `allow_emulator` or `allow_rooted_device` to `true`. Release and profile builds ignore both.

To change which findings warn or block, get approval first (guide section 3), then edit `DeviceRisk` and `DeviceIntegrityState` with their tests.

Test on real phones of both platforms before every release: one wrong check can lock out every user. Checks inside the app can be bypassed, so a high-risk app also needs Play Integrity and App Attest, verified by the server.

## Choose protected screens

Every screen blocks screenshots and recording unless `lib/app/screen_protection_policy.dart` lists it.

- To open a screen, add its route to `_openRoutes`, or its dashboard tab to `_openTabs`.
- To protect it again, remove it from the list.
- Never open a screen that shows personal data.

Check a protected screen on each new iOS version, because the iOS method depends on a system view that Apple can change.

## Send notifications

Send the target screen in `route`:

```json
{
  "notificationType": "PUSH",
  "route": "/history-screen",
  "title": "Your history is ready",
  "body": "Open the app to review it"
}
```

- The app asks for permission after sign-in. To ask when a feature needs it, or to explain why first, change `lib/app/notification_permission_prompt.dart`.
- To allow a new target, add its route to the allowed list in `lib/core/services/notification/`. Unknown routes are ignored, and the sign-in guard still applies.
- To send to one user, get the token from `AbsFirebaseService.getFcmToken()` after sign-in, register it with your server, and unlink it on sign-out.
- Keep the text safe to show on a lock screen.
- `SILENT_PUSH` does nothing until you add behaviour. Use it only to refresh data, never to perform an action.

## Test

```sh
dart format lib test integration_test
flutter analyze
flutter test --coverage
```

| To test | Run |
|---|---|
| Architecture rules | `flutter test test/architecture` |
| One feature | `flutter test test/features/<feature>` |
| Device policy | `flutter test test/core/device_integrity test/app` |
| Design system | `cd packages/slds_flutter && flutter test` |
| Android native code | `cd android && ./gradlew :app:testDevDebugUnitTest -Ptarget=lib/main_dev.dart` |
| Device checks on a device | `flutter test integration_test/device_security_test.dart --flavor dev -d <device-id>` |
| The app on a device | `flutter test integration_test/app_test.dart --flavor dev --dart-define-from-file=config_dev.json -d <device-id>` |

- Use fakes or mocktail through the constructor.
- Test success, refusal, a double tap and a late reply.
- Wrap widgets that use the design system in `ScreenUtilInit` and `SldsTheme`.
- To accept an intended visual change, run `flutter test --update-goldens` in the package and review the new images.

To run the local checks before each commit, use `git config core.hooksPath .githooks`. In your project, CI runs them on every pull request with an Android build and the secret and dependency scans. It builds iOS on pushes to `main`, or when started by hand.

### Maintain the template

CI skips the template repository, so that only real projects use its minutes. This needs **Template repository** ticked in the GitHub settings, under General. Before merging a change to the template:

1. Run the checks above, and the design system and Android native tests.
2. For changes to packages, native code or CI, open the Actions tab, choose CI, then **Run workflow** on your branch.

## Release

1. Complete the "Release" checklist in section 20 of the architecture guide.
2. Tag a clean checkout that has `config_prod.json`, the production Firebase files and signing set up.
3. For Android, sign in to the Firebase CLI so crash symbols can be uploaded.
4. Build:

   ```sh
   bash scripts/release.sh android
   bash scripts/release.sh ios
   ```

5. Keep the symbol files the script names. Crash reports can't be read without them.
6. Test that exact build on real phones, including an update from the previous version.
