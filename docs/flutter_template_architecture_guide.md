# Project facts: Flutter template

Guide version followed: [3.5](flutter_architecture_guide.md)

Security owner: name the adopting project's tech lead and independent reviewer before release.

Modules used: A (username/password demonstration). Modules B–F are selected by the adopting product. The biometric utility is available for integration into an approved app-lock/key flow.

## Architecture decisions

- App composition is under `lib/app/`; router creation and service location occur there.
- `NetworkServiceImpl` uses `api_request_handler` for JSON requests and its configured Dio clients for bounded image downloads. The consumer client is restricted to the primary HTTPS origin. An optional third-party client is restricted to the configured secondary HTTPS origin, has no app-token interceptor, disables redirects, and shares the request deadline and response-size policy. The default response cap is 25 MiB. `api_interceptor.dart` owns consumer token attachment, single-flight refresh and the one permitted GET replay. `request_policy_interceptor.dart` validates destinations and response size; `ApiRequestDeadline` owns the cancellable total request timeout.
- `SessionStore` owns in-memory access decisions and a versioned secure token record. `AuthRepoImpl` performs login, refresh and logout HTTP calls; `AuthSessionServiceImpl` validates refresh responses, persists tokens and clears local state during sign-out. The token interceptor decides when to refresh and invokes the session handler wired during app startup. Stored tokens must be refreshed before admission at startup. Legacy Boolean and cached profile keys are removed. App-wide blocs and cubits are exposed by `GlobalBlocProvider` and reuse GetIt-owned lazy singletons. Profile state clears on sign-out and rejects responses from older session generations; login form controllers remain screen-scoped.
- Secure-storage operations are serialized. Reads that protect a session or encrypted Hive data use the throwing read API so a temporary Keychain/Keystore failure cannot be mistaken for missing data. iOS Keychain records use `first_unlock_this_device`, are not synchronizable, and are re-saved once under those options during foreground startup. Boolean helpers use strict parsing when requested; delete and migration operations verify their results.
- `DeviceIntegrityLogger` uses `jailbreak_root_detection` for best-effort Android/iOS probes at launch and on throttled resume. It logs signal names for jailbreak/root, emulator, debugger, instrumentation, developer mode, external storage and other plugin-reported issues. iOS query schemes are declared in `Runner/Info.plist`. Probe errors are logged by type. The logger is observational only: it never blocks startup, sign-in, navigation or requests and sends no telemetry. These heuristic results can be bypassed or produce false positives; they are not RASP coverage or server-verifiable attestation. An adopting app must define its policy and connect an approved decision to the route guard before claiming device-integrity enforcement.
- The result convention is `Either<Failure, T>`. The network boundary uses `JsonMap` for request parameters and the response envelope; API repositories forward the network result unchanged; the bloc/cubit calls `ApiService` with a domain-model decoder and emits the typed state. This follows the selected SEWA pattern (ARC-3 is a SHOULD). Sign-in state handling is in `LoginBloc` and uses the narrow `SignInSession` interface for generation-safe token persistence. Plain immutable classes, Equatable and sealed state classes provide value equality (ARC-11, CODE-15). Generated DI and localization files are committed.
- SLDS is a local package. Settings use a typed `EnvironmentConfig` populated through per-flavor JSON files passed with `--dart-define-from-file`, matching the SEWA build configuration pattern. `base_url` is required and `third_party_base_url` is optional; when configured, request-level third-party base URLs must match its HTTPS origin exactly. These values are compiled into the app and are not secret. Development and production require matching flavor settings.

## API refresh state

`ApiService.fetchNormalData` accepts an optional generic `previousData` model, and `fetchNormalListData` accepts an optional list. The calling bloc or cubit passes the last successfully loaded value when refreshing. On request or decoding failure, each returns a failure state that still carries that value, so the UI can keep showing its last good data alongside the failure and retry action. Without a prior value, failure-state data is null. `fetchPaginatedData` follows the same retention rule through its required `currentState` argument: a failed request or decode keeps the existing rows and page metadata, while success appends the next page and updates the metadata. The pagination response model and state preserve the API's `pageNumber`, `totalPage`, `totalElement`, `first`, `last`, and `pageSize` fields. These prior values are local UI state; none are added to a request or persisted by `ApiService`. Session-owned values such as profile data must still be cleared on sign-out, and replies from an older session must be rejected.

## Sign-in contract

The example uses HTTPS JSON endpoints `auth/login`, `auth/me`, `auth/refresh`, and `auth/logout`. Login, refresh and logout routes live in `AuthRepoImpl`; update them there if an adopting project's backend uses different routes. Sign-in and refresh return nonempty `accessToken`, `refreshToken` and a positive `expiresIn` (seconds), or a token containing an expiry claim. The server must validate credentials, token integrity and expiry, rotate refresh tokens and revoke sessions. Confirm the actual response schema, refresh and logout semantics, authentication rejection status, and idempotency behavior with the backend before adopting the example.

## Data

| Data | Class | Where stored | Retention |
|---|---|---|---|
| Session tokens | Secret | Device secure storage | Until revocation or sign-out |
| Profile | Personal | App-scoped `ProfileBloc` memory | Cleared at sign-out; stale session replies are rejected |
| Theme / language | Public | Shared preferences | Until changed |
| Hive key | Secret | Secure storage | App lifetime |
| API cache | Legacy | App support | Package initialization and cleanup; API response caching is disabled by default |
| Public images | Public | Platform cache | Public URLs only, maximum 24-hour validation lifetime and 100 cached objects; private/no-store responses are refused |

## Main threats and protections

| Threat | Protection | Verification |
|---|---|---|
| Route bypass | Central default-deny guard | Route guard tests |
| Token leakage | Secure store, allowed HTTPS origin, no raw logging | Session and network tests |
| Stale session response | Profile and network generation checks; profile state clears on sign-out | Session and profile bloc tests |
| Repeated submit | Shared login bloc ignores overlapping requests and resets on login-route entry | Login bloc tests |
| Invalid stored data | Fail-closed restore | Session tests |

## Required adoption decisions (ASK)

Before first production release, obtain written answers for the guide's applicable ASK rules including SEC-6 to SEC-8, NET-9/NET-10, API-1 to API-4, INP-2/INP-12, AUTH-5/AUTH-9/AUTH-14 to AUTH-18, password rules in 15.5, DATA-9/DATA-11, NAV-14 and REL-17/REL-20. Record team, answer and date. Configure the project's real logout and push-token lifecycle (AUTH-11, NAV-16); push registration is opt-in. If account creation is enabled, agree an account deletion flow.

Choose module-specific rules, data classes, laws, native permissions, supported versions, threat model, retention, performance budgets, production signing, Firebase restrictions, privacy disclosures, security contact and remediation deadlines. Review the `jailbreak_root_detection` source, license, native build integration and false-positive behavior before release. Code owners must be actual repository users/groups. Complete independent security review and Android/iOS release and upgrade checks. Scan dependencies and secrets, inspect merged manifests, and record any approved exceptions with expiry.

## Exceptions

No exceptions are approved by this template. A new project must record any exception against its rule ID, reason, risk, approver and expiration.

The UAT flavor uses a separate app ID and Firebase configuration. Flavor-scoped assets keep non-production env files out of production builds. The production server address must still be independently verified at release.

Gradle wrapper checksum source: https://gradle.org/release-checksums/ (9.5.1 complete distribution). Secret detection uses the GitLab pipeline template; run and review the scan in the adopting GitLab repository.

Dependency scanning and SPDX package inventory are configured in GitLab using OSV-Scanner 2.8.1. The CI job must run against the actual project and its vulnerabilities reviewed. See https://google.github.io/osv-scanner/output/ and https://docs.gitlab.com/user/application_security/secret_detection/pipeline/.

## Verification and remaining release checks

The root static analyzer, architecture tests, mocked network/session tests, and widget tests are local gates. Real authentication, refresh, revocation, Firebase and Android/iOS native builds require actual environment values, certificates and device testing. The template does not have a real production backend, code owners, or provisioning and signing credentials. Complete these project-specific checks, accessibility/performance measurement, privacy and SDK assessment, account deletion where applicable, independent review, and API agreement before claiming production compliance.

### Alignment status (template verification)

| Area | Implemented or checked | Outstanding validation |
|---|---|---|
| ARC, DES, CODE | App composition, feature public files, typed results, strict analyzer, architecture tests | Continued review of size targets and shared package conventions |
| STATE, ERR | GlobalBlocProvider lifecycle, duplicate-submit and stale-session protection, sanitized failures, startup retry | Real startup and navigation lifecycle checks |
| DATA, CRY, NET | Serialized secure storage, device-only iOS Keychain settings and migration, secure session record, encrypted Hive storage, isolated HTTPS clients for the configured primary and optional third-party origins, 25 MiB response cap, safe refresh, cached public image loader | iOS first-install Keychain cleanup, real transport and storage verification, project-specific data protection |
| INP, NAV, AUTH | Central route guard, obscured credentials, input bounds, logout cleanup, refresh single-flight | Server revocation, idempotency and push-token unlink contract, real-device refusals |
| PLT | Native backup exclusions, TLS configuration, disabled deep links, distinct flavors | Merged manifests, signing/provisioning, screen privacy requirements |
| UX | Localized login and failure text, shared SLDS controls, component contrast and tap-target tests | Actual device screen-reader, large-text, contrast and performance checks |
| TEST, REL | 57 root tests and 8 design-system tests pass; strict analysis and formatting pass locally. Locked dependency resolution, secret scan and dependency/SBOM CI jobs configured. | Measured root coverage 36.9% (below the guide's target); CI execution, dependency risk review, independent security review, release and upgrade testing |

The existing SLDS Sinhala pixel-contrast assertion incorrectly sampled the fallback glyph fringe. The revised test asserts the rendered button's resolved foreground/background contrast ratio for every script and retains the pixel guideline for other controls. Both missing geometry golden baselines were generated and verified. Real-device typography must still be reviewed.
