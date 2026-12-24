# Testing

Follow section 18 of the [Flutter architecture guide](flutter_architecture_guide.md).

| Level | Example | Command |
|---|---|---|
| Architecture | `test/architecture/architecture_test.dart` | `flutter test test/architecture` |
| Unit | `test/features/auth/login_bloc_test.dart` | `flutter test test/features/auth` |
| Session | `test/core/session/session_store_test.dart` | `flutter test test/core/session` |
| Routing | `test/app/route_guard_test.dart` | `flutter test test/app` |
| Widget | `test/core/widgets/app_network_image_test.dart` | `flutter test test/core/widgets` |
| Device integration | `integration_test/app_test.dart` | `flutter test integration_test/app_test.dart --flavor dev --dart-define-from-file=config_dev.json -d <device-id>` |

Use constructor injection with fakes or mocktail. Repos return `Either<Failure, T>`. Cover success, refusal, double-submit and late-response cases. UI that consumes SLDS tokens needs a `ScreenUtilInit` and `SldsTheme` parent. For device integration tests, copy `config.json.example` to the ignored `config_dev.json`, set `app_env` to `dev`, configure the dev API origin, and set `third_party_base_url` only if the feature needs the approved secondary HTTPS origin. Also configure the dev Firebase files. Flutter reads the JSON at build time through Dart defines; the values are extractable from the app and must not contain secrets.

```sh
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test --coverage
```

CI runs architecture, unit and widget tests on each merge request. Real-device integration, release smoke testing and upgrade testing need a device-capable runner and the project's real backend. Test production builds on Android and iOS before release. Aim for 80% business logic coverage and near-complete security coverage. Record manual checks and agreed API fixtures in the project guide.
