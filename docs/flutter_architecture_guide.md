# Flutter architecture guide

|                 |                                                                                                   |
| --------------- | ------------------------------------------------------------------------------------------------- |
| Version         | 3.5                                                                                               |
| Applies to      | Every Flutter app for Android and iOS. Web and desktop need extra rules that are not written yet. |
| Architecture    | Clean Architecture                                                                                |
| Checked against | Flutter 3.44, Dart 3.12                                                                           |
| Owner           | Siddhartha Sapkota                                                                                |
| Review          | Every 6 months, and after any security incident                                                   |

This is the shared baseline for structure, code quality and security in all our Flutter apps, whatever they do. Each project also has its own guide, which holds these rules plus its own (section 21).

Following this guide lowers risk; it doesn't prove an app is secure. High-risk apps also need a threat model and an independent security test.

## Contents

**Start here**

- [Quick start](#quick-start)

1. [How to use this guide](#1-how-to-use-this-guide)
2. [Principles](#2-principles)
3. [Security changes need approval first](#3-security-changes-need-approval-first)

**Structure and code quality**

4. [Clean Architecture and shared code](#4-clean-architecture-and-shared-code)
5. [SOLID and basic design](#5-solid-and-basic-design)
6. [Code standards](#6-code-standards)
7. [State, async and object lifetimes](#7-state-async-and-object-lifetimes)
8. [Errors, logging and reliability](#8-errors-logging-and-reliability)

**Core security**

9. [Data, privacy and storage](#9-data-privacy-and-storage)
10. [Cryptography](#10-cryptography)
11. [Networking](#11-networking)
12. [Input, files and sensitive actions](#12-input-files-and-sensitive-actions)
13. [Routing, deep links and notifications](#13-routing-deep-links-and-notifications)
14. [Screens and platform settings](#14-screens-and-platform-settings)

**By feature**

15. [Module A: sign-in and sessions](#15-module-a-sign-in-and-sessions)
16. [Modules B to F](#16-modules-b-to-f)

**Delivery**

17. [Accessibility, localisation and performance](#17-accessibility-localisation-and-performance)
18. [Testing](#18-testing)
19. [Build, dependencies and release](#19-build-dependencies-and-release)
20. [Checklists](#20-checklists)
21. [Project guide](#21-project-guide)
22. [References](#22-references)

---

## Quick start

The rules that matter every day. Learn these first, and look up the rest when you need it.

**Before you code**

1. Changing how security code behaves? Get a clear yes first (section 3).
2. Look for an existing component before writing a new one.
3. Put code in the right layer: `presentation` → `domain` ← `data` (section 4).

**While you code**

4. Screens show state. They never call the network or storage.
5. Repositories return a value or a failure with a code. Users never see server or exception text.
6. Everything from outside is untrusted: links, notifications, files, QR codes, server replies.
7. When a security check can't run or isn't understood, refuse.
8. Tokens and secrets go in secure storage only, never in logs, links or git.
9. All requests use the shared HTTPS client with time limits.
10. Every route goes through the guard, and is protected unless listed as public.
11. Buttons that submit, change or delete something ignore a second tap.
12. Check `context.mounted` after `await`, and close what you open. Never change a model, state or list in place.
13. No comment unless it explains a reason the code can't show.

**Before you open a pull request**

14. Sign-out clears any user data you added.
15. Logic and security changes have tests, including the refusals.
16. Format, analysis and tests pass.
17. Needs something from another team? Raise it and write down the answer.

### Find the rules for your task

You don't need to read the whole guide. Read the quick start, then the sections for your task.

| I want to                                              | Read section                                                                                                                                                                           |
| ------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Add a feature or screen                                | [4](#4-clean-architecture-and-shared-code), [7](#7-state-async-and-object-lifetimes), [13](#13-routing-deep-links-and-notifications), [17](#17-accessibility-localisation-and-performance) |
| Call an API                                            | [8](#8-errors-logging-and-reliability), [11](#11-networking)                                                                                                                             |
| Store something on the device                          | [9](#9-data-privacy-and-storage), [10](#10-cryptography)                                                                                                                                 |
| Take user input or handle files                        | [12](#12-input-files-and-sensitive-actions)                                                                                                                                             |
| Work on sign-in or sign-out                            | [3](#3-security-changes-need-approval-first), [15](#15-module-a-sign-in-and-sessions)                                                                                                    |
| Add a link or notification                             | [13](#13-routing-deep-links-and-notifications)                                                                                                                                          |
| Use the camera, location or files, or show web content | [14](#14-screens-and-platform-settings), [16](#16-modules-b-to-f)                                                                                                                        |
| Work on app lock or device checks                      | [3](#3-security-changes-need-approval-first), [16](#16-modules-b-to-f)                                                                                                                   |
| Take payments                                          | [3](#3-security-changes-need-approval-first), [16](#16-modules-b-to-f)                                                                                                                   |
| Add or upgrade a package                               | [3](#3-security-changes-need-approval-first), [19](#19-build-dependencies-and-release)                                                                                                   |
| Fix a bug                                              | [18](#18-testing)                                                                                                                                                                       |
| Prepare a release                                      | [19](#19-build-dependencies-and-release), [20](#20-checklists)                                                                                                                           |

---

## 1. How to use this guide

**Rule format.** Each rule has an ID to quote in reviews, and a level. IDs never change, so new rules may appear out of number order.

- **MUST:** required, and the Flutter team can do it alone. Breaking it needs a recorded exception.
- **SHOULD:** the default. Doing something else is fine with a short reason in the pull request.
- **ASK:** depends on another team, such as backend or the client. It doesn't block Flutter work, but it must be raised.

The tag at the end says how the rule is checked: `lint`, `test`, `CI` or `review`. For ASK it names the team: `backend`, `web`, or `client` (the client, product owner or legal). Tools named in this guide are examples; another tool that does the job is fine.

**Choose modules at project start.** Sections 2 to 14 and 17 to 20 apply to every app.

| Module                    | Use it when the app has                                    |
| ------------------------- | ---------------------------------------------------------- |
| A. Sign-in and sessions   | User accounts of any kind                                  |
| B. App lock               | Sensitive personal data on the device                      |
| C. Device features        | Camera, location, contacts, files, calls                   |
| D. Web content            | A WebView                                                  |
| E. High risk              | Data or actions that could seriously harm users if misused |
| F. Payments and purchases | Anything the user pays for in the app                      |

**What belongs here.** Only rules that make sense in any Flutter app, or in any app that uses a module. Rules about one product, client, country or industry go in the project guide.

**Project guides** may add rules or make them stricter. They can't weaken a MUST without an exception.

**Exceptions** record the rule ID, reason, risk, who approved it and an expiry date. An expired exception counts as a violation.

**ASK rules.** Many protections work only on the server. So that they aren't forgotten:

- **SEC-6 (MUST, review).** At project start, send the ASK rules that apply to the team that owns them. Record who answered and what they said.
- **SEC-7 (MUST, review).** If the answer is no, don't build an imitation of the protection in the app. Record the risk. **No answer by release counts as no.**
- **SEC-8 (MUST, review).** Some ASK rules protect every user's account and data: INP-2, NET-9, AUTH-9, IAM-5, PWD-5, PWD-8, SOC-2 to SOC-5, SOC-12, OTP-1, KEY-2 and PAY-4, where they apply. Before the first production release, each has a written yes, or the security owner and product owner have both accepted the risk in writing. The Flutter team never accepts it alone.

**Existing apps.** Don't rewrite an app to match this guide.

1. New code follows it from today.
2. Fix MUST rules about secrets, tokens, sessions and access first.
3. Improve other old code when you are already changing it.
4. Turn on lints and tests one at a time, with current failures listed as exceptions.

---

## 2. Principles

- **The app is not a security boundary.** Anything in it can be read, changed or replayed. Rules that protect data or money are enforced on the server.
- **Fail closed.** If a check can't run, can't read its data or gets an unknown answer, refuse.
- **No defaults that grant.** Missing role means no access. Missing expiry means expired.
- **One gate per decision.** Each security decision lives in one place that every path uses.
- **Nothing from outside is trusted:** links, notifications, files, QR codes, clipboard, native messages, web content, remote settings and server responses.
- **Least data, least permission.** Don't collect, store or request what the feature doesn't need.
- **Keep the last good state.** A failed refresh never deletes valid data.
- **Simple beats clever.** Code that is easy to read is easier to secure.

---

## 3. Security changes need approval first

**SEC-1 (MUST, review).** Never change how security-related code **behaves** without approval **before** the change. This applies to every developer and every automated tool, even when the change looks small or another task implies it.

Before changing anything, state:

1. What will change, and where.
2. Why it is needed.
3. Who could be locked out if it is wrong.
4. What could get through if it is wrong.
5. How it will be tested and rolled back.

Then wait for a clear yes from the project's security owner. Silence is not approval.

**What counts as security-related:** sign-in, sessions, tokens, roles, secure storage, cryptography, networking trust and pinning, route guards, permissions, input validation at a trust boundary, WebView settings, integrity checks, app lock, signing, obfuscation, security dependencies, and the platform settings in section 14.

**No approval needed** when behaviour can't change: ordinary text, translations, layout, colours, comments, new tests, or renaming classes and variables.

**These look harmless but do need approval:**

- Renaming a storage key, key alias, channel name, route or app ID. Users can lose their session or data.
- Removing or weakening a security test.
- Changing the wording of a consent, permission or security warning.
- Upgrading a package that handles sign-in, storage, cryptography or web content.

If you aren't sure, ask.

- **SEC-2 (MUST, review).** Someone other than the author reviews the finished change as well. On a one-person project, ask a developer from another project.
- **SEC-3 (MUST, review).** If you find a security problem while doing other work, report it. Don't fix it silently in an unrelated change.
- **SEC-4 (MUST, review).** In an emergency the security owner may approve verbally. Record it the same day.
- **SEC-9 (MUST, review).** Every project names a security owner, normally the tech lead. Nobody approves their own change: when the owner is the author, another senior developer approves it.
- **SEC-5 (SHOULD, CI).** List security paths in `CODEOWNERS` so the review is required automatically.

---

## 4. Clean Architecture and shared code

Code is split into three layers. **Dependencies point inwards: `presentation` and `data` know `domain`; `domain` knows neither.** Business rules can then be tested without a screen or a server, and the API or UI can change without touching them.

```
presentation  →  domain  ←  data
 screens          entities      API models
 state objects    interfaces    repository implementations
                  use cases     API and storage access
```

```
lib/
  main_<flavor>.dart   entry points only
  app/                 router, dependency setup, app shell
  core/                shared code that knows no feature
  features/
    <feature>/
      <feature>.dart   the only file other features may import
      domain/          entities, repository interfaces, use cases
      data/            API models, repository implementations
      presentation/    screens, widgets, state objects
packages/              local packages, each with its own tests
```

| From              | May import                                                | Never imports                                       |
| ----------------- | --------------------------------------------------------- | --------------------------------------------------- |
| `app/`          | everything in `lib/`                                    |                                                     |
| `presentation/` | `domain/`, `core/`                                    | `data/`, HTTP clients, storage, platform channels |
| `data/`         | `domain/`, `core/`                                    | `presentation/`                                   |
| `domain/`       | plain Dart, shared types such as `Failure` in `core/` | Flutter, `data/`, `presentation/`               |
| Any feature       | another feature's public file                             | `app/`, another feature's internals               |
| `core/`         | packages                                                  | `app/`, any feature                               |
| `packages/*`    | published packages                                        | anything in `lib/`                                |

- **ARC-1 (MUST, test).** Imports follow the table, with no cycles between features.
- **ARC-2 (SHOULD, review).** When `core` needs something a feature owns, `core` defines a small interface and `app/` connects the implementation.
- **ARC-3 (SHOULD, review).** API models are converted to entities in `data/`. A changed API field shouldn't touch a screen.
- **ARC-4 (SHOULD, review).** Local packages hold no app names, routes, backend codes or product rules. The app passes them in.
- **ARC-5 (SHOULD, review).** Record major decisions in a short note: the decision, the reason, and what was rejected.
- **ARC-6 (SHOULD, review).** Search for an existing component before writing a new one.
- **ARC-12 (MUST, review).** Security code exists once. Never copy it; share it.
- **ARC-7 (SHOULD, review).** No dumping grounds named `utils`, `helpers` or `common`. Name files after what they do.
- **ARC-8 (MUST, test).** Every feature that has data has all three layers. A screen-only feature needs only `presentation/`.
- **ARC-9 (MUST, review).** Repository interfaces live in `domain/`, implementations in `data/`.
- **ARC-10 (SHOULD, review).** Add a use case only when it holds a business rule, combines several repositories, or is used by several state objects. Otherwise the state object calls the repository interface directly. Don't write use cases that only pass a call on.

**Default packages**

| Need                  | Default                                                  |
| --------------------- | -------------------------------------------------------- |
| State management      | `flutter_bloc`                                         |
| Routing               | `go_router`                                            |
| HTTP                  | `dio`                                                  |
| Dependency injection  | `get_it` with `injectable`                           |
| Results               | `fpdart` (`Either<Failure, T>`, failure on the left) |
| Models and states     | `freezed`; plain `sealed` classes for simple states  |
| Secrets on the device | `flutter_secure_storage`                               |

- **ARC-11 (SHOULD, review).** A project that chooses something else records the reason in its own guide. The rules stay the same.

**Where shared code goes**

| Situation                                            | Do this                                                   |
| ---------------------------------------------------- | --------------------------------------------------------- |
| Used by one feature                                  | Keep it in that feature                                   |
| A second feature needs it, for the same reason       | Move it to `core/`                                      |
| Looks similar, but will change for different reasons | Leave it duplicated                                       |
| Several apps need it                                 | Make a versioned internal package with an owner and tests |

### Example feature

A small `notes` feature. Every feature follows the same shape.

`domain/note.dart`: the entity, plain Dart.

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'note.freezed.dart';

@freezed
abstract class Note with _$Note {
  const factory Note({required String id, required String text}) = _Note;
}
```

`domain/note_repository.dart`: what the feature needs, not how it is done.

```dart
import 'package:my_app/core/error/failure.dart';
import 'package:my_app/features/notes/domain/note.dart';

abstract interface class NoteRepository {
  FutureResult<Note> create(String text, {required String requestKey});
}
```

`data/note_model.dart`: the API's shape. Bad data gives `null`, never a guess.

```dart
import 'package:my_app/features/notes/domain/note.dart';

class NoteModel {
  const NoteModel({required this.id, required this.body});

  final String id;
  final String body;

  static NoteModel? fromJson(Map<String, Object?> json) => switch (json) {
    {'id': final String id, 'body': final String body} => NoteModel(
      id: id,
      body: body,
    ),
    _ => null,
  };

  Note toEntity() => Note(id: id, text: body);
}
```

`data/note_repository_impl.dart`: gets the data and converts it.

```dart
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:my_app/core/error/failure.dart';
import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/features/notes/data/note_model.dart';
import 'package:my_app/features/notes/domain/note.dart';
import 'package:my_app/features/notes/domain/note_repository.dart';

@LazySingleton(as: NoteRepository)
class NoteRepositoryImpl implements NoteRepository {
  const NoteRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  FutureResult<Note> create(String text, {required String requestKey}) async {
    final response = await _api.post(
      '/notes',
      body: {'body': text, 'requestKey': requestKey},
    );
    return response.flatMap((json) {
      final model = NoteModel.fromJson(json);
      return model == null
          ? const Left(Failure(FailureCode.invalidResponse))
          : Right(model.toEntity());
    });
  }
}
```

`presentation/create_note_cubit.dart`: depends only on the interface. A second tap is ignored.

```dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:my_app/core/error/failure.dart';
import 'package:my_app/features/notes/domain/note.dart';
import 'package:my_app/features/notes/domain/note_repository.dart';

sealed class CreateNoteState {
  const CreateNoteState();
}

class CreateNoteReady extends CreateNoteState {
  const CreateNoteReady();
}

class CreateNoteSaving extends CreateNoteState {
  const CreateNoteSaving();
}

class CreateNoteDone extends CreateNoteState {
  const CreateNoteDone(this.note);
  final Note note;
}

class CreateNoteFailed extends CreateNoteState {
  const CreateNoteFailed(this.code);
  final FailureCode code;
}

@injectable
class CreateNoteCubit extends Cubit<CreateNoteState> {
  CreateNoteCubit(this._notes) : super(const CreateNoteReady());

  final NoteRepository _notes;

  Future<void> save(String text, {required String requestKey}) async {
    if (state is CreateNoteSaving || state is CreateNoteDone) return;
    emit(const CreateNoteSaving());
    final result = await _notes.create(text, requestKey: requestKey);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => CreateNoteFailed(failure.code),
        CreateNoteDone.new,
      ),
    );
  }
}
```

The screen shows `CreateNoteState` and calls `save`. It creates one `requestKey` per note and reuses it on retry (INP-12). Avoid class names that packages already use: `fpdart` and `injectable` both export `Order`, for example.

### Architecture test

Copy to `test/architecture/architecture_test.dart` and change `_package`.

```dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _package = 'my_app';
const _maxLines = 600;
const _sizeExceptions = <String>{};
const _domainPackages = {
  'collection',
  'equatable',
  'freezed_annotation',
  'fpdart',
  'injectable',
  'meta',
};

final _directive = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

Iterable<File> _dartFiles(String tedroot) => Directory(root)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'))
    .where((f) => !RegExp(r'\.(g|freezed|config)\.dart$').hasMatch(f.path));

String _path(File file) => file.path.replaceAll(r'\', '/');

String _target(String from, String uri) {
  const prefix = 'package:$_package/';
  if (uri.startsWith(prefix)) return 'lib/${uri.substring(prefix.length)}';
  if (uri.contains(':')) return uri;
  return Uri.parse(from).resolve(uri).path;
}

Map<String, Set<String>> _graph() => {
  for (final file in _dartFiles('lib'))
    _path(file): {
      for (final match in _directive.allMatches(file.readAsStringSync()))
        _target(_path(file), match[1]!),
    },
};

String? _feature(String path) =>
    RegExp('^lib/features/([^/]+)/').firstMatch(path)?.group(1);

void main() {
  final graph = _graph();

  List<String> violations(bool Function(String from, String to) forbidden) => [
    for (final MapEntry(key: from, value: targets) in graph.entries)
      for (final to in targets)
        if (forbidden(from, to)) '$from -> $to',
  ];

  test('core imports no feature and no app code', () {
    expect(
      violations(
        (from, to) =>
            from.startsWith('lib/core/') &&
            (to.startsWith('lib/features/') || to.startsWith('lib/app/')),
      ),
      isEmpty,
    );
  });

  test('features never import app code', () {
    expect(
      violations(
        (from, to) => _feature(from) != null && to.startsWith('lib/app/'),
      ),
      isEmpty,
    );
  });

  test('features use only the public file of another feature', () {
    expect(
      violations((from, to) {
        final source = _feature(from);
        final target = _feature(to);
        return source != null &&
            target != null &&
            source != target &&
            to != 'lib/features/$target/$target.dart';
      }),
      isEmpty,
    );
  });

  test('domain is plain Dart and knows no other layer', () {
    expect(
      violations((from, to) {
        if (!from.contains('/domain/')) return false;
        if (to.startsWith('dart:')) return to == 'dart:ui' || to == 'dart:io';
        if (to.startsWith('package:')) {
          return !_domainPackages.contains(to.substring(8).split('/').first);
        }
        return to.contains('/data/') || to.contains('/presentation/');
      }),
      isEmpty,
    );
  });

  test('presentation never imports data', () {
    expect(
      violations(
        (from, to) => from.contains('/presentation/') && to.contains('/data/'),
      ),
      isEmpty,
    );
  });

  test('features have no import cycle of any length', () {
    final uses = <String, Set<String>>{};
    for (final MapEntry(key: from, value: targets) in graph.entries) {
      final source = _feature(from);
      if (source == null) continue;
      for (final target in targets.map(_feature).nonNulls) {
        if (target != source) (uses[source] ??= {}).add(target);
      }
    }

    final done = <String>{};
    List<String>? findCycle(String node, List<String> path) {
      if (path.contains(node)) return [...path, node];
      if (done.contains(node)) return null;
      for (final next in uses[node] ?? const <String>{}) {
        final cycle = findCycle(next, [...path, node]);
        if (cycle != null) return cycle;
      }
      done.add(node);
      return null;
    }

    for (final feature in uses.keys) {
      expect(findCycle(feature, const []), isNull);
    }
  });

  test('files stay within the size limit', () {
    final tooLong = [
      for (final file in _dartFiles('lib'))
        if (!_sizeExceptions.contains(_path(file)) &&
            file.readAsLinesSync().length > _maxLines)
          _path(file),
    ];
    expect(tooLong, isEmpty);
  });
}
```

An existing project can list its current long files in `_sizeExceptions` and shrink the list over time. Never add new files to it without a reason.

---

## 5. SOLID and basic design

| Principle                       | In a Flutter app                                                                                                                              |
| ------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------- |
| **S**ingle responsibility | A screen displays, a state object decides, a repository gets data. If you need "and" to describe a class, split it.                           |
| **O**pen/closed           | Add a sign-in method, export format or notification type as a new implementation of an interface, not another branch in a growing `switch`. |
| **L**iskov substitution   | Every implementation, including test fakes, keeps the same promises about results and errors.                                                 |
| **I**nterface segregation | Many small interfaces. A class that only needs the access token shouldn't depend on the whole auth service.                                   |
| **D**ependency inversion  | Business logic depends on interfaces received through the constructor. It never creates or looks up its own services.                         |

- **DES-1 (SHOULD, review).** Classes receive dependencies through the constructor. Service locators such as `get_it` are used only where the app is wired together.
- **DES-2 (SHOULD, review).** Create an interface when it crosses a layer, has several implementations or is needed by a test. Not for every class.
- **DES-3 (SHOULD, review).** Build what is needed now (YAGNI), in the simplest form that works (KISS).
- **DES-4 (SHOULD, review).** Prefer composition to inheritance, for widgets too.
- **DES-5 (SHOULD, review).** Each fact has one source of truth. Don't keep a second copy that has to be kept in step.

---

## 6. Code standards

**Size**

| Item                            | Target    | Needs a reason above              |
| ------------------------------- | --------- | --------------------------------- |
| File                            | 300 lines | 400 lines (600 is the hard limit) |
| Function, including `build()` | 30 lines  | 50 lines                          |
| Nesting                         | 2 levels  | 3 levels                          |
| Positional parameters           | 2         | 3; then use named parameters      |

- **CODE-1 (MUST, test).** No file is longer than 600 lines; the architecture test fails above that. Between 400 and 600, say why in the pull request. Generated files don't count. Other limits are targets, checked in review.
- **CODE-2 (SHOULD, review).** Split by responsibility, not to satisfy the number. Three files that only make sense together are worse than one.

**Comments**

- **CODE-3 (MUST, review).** Default to no comment. Add one only for a reason the code can't show: a workaround, a hidden constraint, a security decision or an outside contract.
- **CODE-4 (MUST, review).** One line, two at most. Never restate the code or explain standard Flutter behaviour.
- **CODE-5 (MUST, review).** When you change a file, check every comment in it and fix those that break these rules.
- **CODE-6 (SHOULD, review).** No commented-out code. No `TODO` without a ticket number.

```dart
// Bad: repeats the code.
// Set loading to true
isLoading = true;

// Good: explains what the code can't.
// The server rejects a second request with the same key within 30 s.
await Future<void>.delayed(retryDelay);
```

**Naming and types**

- **CODE-7 (SHOULD, review).** Names say what something is or does: `AccessTokenStore`, not `Helper` or `Manager2`.
- **CODE-8 (MUST, review).** No `dynamic` outside JSON parsing. Parse JSON into typed models at once.
- **CODE-9 (MUST, review).** Models, entities and states are immutable: only `final` fields, with a `const` constructor where possible. To change one, create a new object.
- **CODE-14 (MUST, review).** Never change a list or map held by a model or state. Build a new one. When a list comes from code that keeps using it, pass a copy: `List.of(items)`.
- **CODE-15 (SHOULD, review).** Models and states compare by value. `freezed` is the default, since it generates equality and a `copyWith` that can clear a field to `null`. Simple states with few or no fields can be plain `sealed` classes. Use one style per project.
- **CODE-16 (MUST, review).** `freezed` classes print every field, in release builds too. For a class holding tokens, passwords or personal data, write a `toString()` that hides them, or use `@Freezed(toStringOverride: false)`.
- **CODE-17 (SHOULD, CI).** Either commit generated files or generate them in CI. Choose one per project.
- **CODE-10 (SHOULD, review).** Use enums or sealed classes when only one state can be true at a time. Separate fields are fine for things that really are independent, such as in forms and search.
- **CODE-11 (SHOULD, review).** Storage keys, route names and header names are constants in one place.
- **CODE-12 (MUST, review).** Generated code is never edited by hand.

```dart
// Bad: also changes the old state, so the screen may not update.
state.notes.add(note);
emit(state);

// Good: a new list in a new state.
emit(state.copyWith(notes: [...state.notes, note]));
```

**Lints.** Start every project with this `analysis_options.yaml`:

```yaml
include: package:flutter_lints/flutter.yaml

analyzer:
  language:
    strict-casts: true
    strict-inference: true
    strict-raw-types: true
  errors:
    unawaited_futures: error
    avoid_print: error
  exclude:
    - "**/*.g.dart"
    - "**/*.freezed.dart"
    - build/**

linter:
  rules:
    - always_use_package_imports
    - avoid_dynamic_calls
    - avoid_print
    - avoid_void_async
    - cancel_subscriptions
    - close_sinks
    - only_throw_errors
    - prefer_final_locals
    - unawaited_futures
    - use_build_context_synchronously
```

- **CODE-13 (MUST, CI).** `dart format` and `flutter analyze` pass with no issues. An `// ignore:` needs a reason beside it.

**AI tools**

- **AI-1 (MUST, review).** Never put secrets, personal data or client-confidential code into a tool that the company, and the client where needed, hasn't approved.
- **AI-2 (MUST, review).** The developer who submits generated code owns it: they understand it, test it and answer for it in review.
- **AI-3 (MUST, review).** Section 3 applies in full. A tool never approves its own security change.
- **AI-4 (SHOULD, review).** Check that suggested packages exist, are the real ones and are maintained before adding them.

---

## 7. State, async and object lifetimes

The rules apply to any state management library. Use one per app.

**State**

- **STATE-1 (SHOULD, review).** Each piece of state has one owner. Others read it or ask the owner to change it.
- **STATE-2 (MUST, review).** `build()` has no side effects: no requests, writes or navigation.
- **STATE-3 (MUST, review).** Screens call state objects, state objects call use cases or repository interfaces, and only `data/` touches the network or storage.
- **STATE-4 (SHOULD, review).** A screen that loads data handles loading, empty, error and success. Static screens don't need this.
- **STATE-5 (SHOULD, review).** One-time events such as "show message" or "go to next page" aren't stored as lasting state, or they fire again on rebuild.
- **STATE-6 (SHOULD, test).** Decide what happens when actions overlap: ignore, queue, or replace the earlier one. A search keeps the newest result; a submit button ignores the second tap.

**Lifetimes**

| Lifetime | Examples                          | Ends                       |
| -------- | --------------------------------- | -------------------------- |
| App      | HTTP client, theme, logger        | Never                      |
| Session  | Profile, user's own lists, drafts | Sign-out or account switch |
| Screen   | Form state, controllers           | Screen closes              |

- **STATE-7 (SHOULD, review).** Give every object the shortest lifetime that works.
- **STATE-8 (MUST, test).** Everything with a session lifetime is cleared at sign-out. A test lists these objects and checks them.
- **STATE-9 (MUST, test).** A response that arrives after its session ended is dropped, or one user's data can appear for the next.
- **STATE-10 (SHOULD, review).** No global mutable variables.

**Async**

- **STATE-11 (MUST, lint).** `async` functions return `Future`, not `void`. Futures are awaited, or wrapped in `unawaited(...)` on purpose.
- **STATE-12 (MUST, lint).** Check `context.mounted` after an `await` before using `context`.
- **STATE-13 (MUST, review).** Cancel subscriptions, timers and controllers in `dispose` or `close`.
- **STATE-14 (SHOULD, review).** Large JSON, image and crypto work runs in an isolate.

---

## 8. Errors, logging and reliability

**Errors**

- **ERR-1 (MUST, review).** Repositories return one result type everywhere, holding either a value or a failure. They don't throw to the UI or return `null` for "failed".
- **ERR-2 (SHOULD, review).** A failure carries a code. The UI turns the code into translated text.
- **ERR-3 (MUST, test).** Never show server or exception text to users. Have a generic message for unknown codes.
- **ERR-4 (SHOULD, review).** Catch specific exceptions. Catch-all blocks are fine in top-level handlers, clean-up steps and security checks that must refuse on any error.
- **ERR-5 (MUST, review).** Never ignore an error silently.
- **ERR-6 (SHOULD, review).** Errors the user must act on stay on screen beside the field. Toasts are for success.

**Logging and crash reports**

- **ERR-7 (MUST, lint).** Use one logger. `print` and `debugPrint` also write in release builds, and the `avoid_print` lint doesn't catch `debugPrint`, so search for it in CI.
- **ERR-8 (MUST, review).** Never send tokens, passwords, one-time codes, personal data or full request bodies to logs, crash reports or analytics. Send the request ID, error code and status.
- **ERR-16 (MUST, review).** Tools that log every request or state change, such as Dio's `LogInterceptor` or a `BlocObserver`, run only in debug builds, and still hide tokens and personal data.
- **ERR-9 (MUST, review).** Set both `FlutterError.onError` and `PlatformDispatcher.instance.onError`.
- **ERR-10 (SHOULD, review).** Report unexpected *caught* errors in release too, with the operation and error type only. Otherwise production failures are invisible.
- **ERR-11 (SHOULD, review).** Set `ErrorWidget.builder` to a friendly message. The release default is a blank box.

**Reliability**

- **ERR-12 (MUST, test).** If start-up fails, show an error screen with a retry, never an endless splash.
- **ERR-13 (MUST, test).** Only retry requests that are safe to repeat. Wait longer each time, with a limit.
- **ERR-14 (SHOULD, review).** Decide what each screen does offline.
- **ERR-15 (SHOULD, test).** Stored data has a version. Test upgrading from the oldest supported release and recovering from damaged data. For Module E apps this is a MUST.

---

## 9. Data, privacy and storage

**Classify data at project start**

| Class     | Examples                                                           | Storage                                                            |
| --------- | ------------------------------------------------------------------ | ------------------------------------------------------------------ |
| Secret    | Tokens, keys, PIN material                                         | Keychain or Keystore                                               |
| Sensitive | Identity documents and anything that could harm the user if leaked | Avoid storing; otherwise encrypted, with the key in secure storage |
| Personal  | Name, email, address, activity                                     | Encrypted, only if needed offline                                  |
| Public    | Theme, language, public content                                    | `shared_preferences` or files                                    |

- **DATA-1 (SHOULD, review).** Write a one-page threat model: what data, who would want it, how they could get it, and what stops them. Update it for new data types or entry points. For Module E apps this is a MUST.
- **DATA-2 (MUST, review).** Flags that grant access never go in `shared_preferences`. Better, don't store them; read them from the token or server.
- **DATA-3 (MUST, test).** A failed read of security data throws. `null` usually means "not set", which can be read as "allowed".
- **DATA-4 (MUST, review).** iOS Keychain items use a "this device only" class.
- **DATA-5 (MUST, review).** Sensitive API responses aren't cached on disk. Temporary files are deleted after use.
- **DATA-13 (MUST, review).** The key for an encrypted database or file is random, created on the device and kept in secure storage. Never build it into the app or make it from a user ID.
- **DATA-6 (MUST, review).** Don't copy secrets to the clipboard.
- **DATA-7 (SHOULD, test).** iOS Keychain items survive uninstalling. Clear them on a true first install only.
  - iOS can start an app before the phone's first unlock, when preferences look empty. Clear only when protected data is available.
  - When you first add this check, existing users have no marker either. Handle the upgrade, or you sign everyone out.

**Privacy**

- **DATA-8 (SHOULD, review).** Collect only what a feature needs, and set how long it is kept.
- **DATA-9 (ASK, client).** Users who can create an account must be able to delete it in the app; Apple rejects apps without this, and Google Play has its own rules. Agree what the server deletes and keeps.
- **DATA-10 (SHOULD, review).** Review what each third-party SDK collects before adding it.
- **DATA-14 (MUST, review).** Don't track users across other companies' apps or websites without their permission. On iOS this needs the system tracking prompt.
- **DATA-11 (ASK, client).** The privacy policy, iOS privacy manifest, App Store privacy details and Play Data safety form match what the app does. The Flutter team supplies the facts; the policy owner approves the text.
- **DATA-12 (MUST, review).** No real personal data in tests, screenshots or development environments.

**Offline data**

- **OFF-1 (SHOULD, review).** List what is kept offline, why, and for how long. Delete it when that time ends.
- **OFF-2 (MUST, test).** Offline personal data is encrypted and removed at sign-out.
- **OFF-3 (SHOULD, review).** Show when data may be out of date.
- **OFF-5 (MUST, test).** Offline data never decides access or the result of a sensitive action.
- **OFF-4 (ASK, backend).** Agree what happens when the same item changed on the phone and the server.

---

## 10. Cryptography

- **CRY-1 (MUST, review).** Never invent an algorithm or protocol. Use the platform's or a well-maintained library.
- **CRY-2 (MUST, review).** For encryption code we write, use AES-256-GCM. For hashing use SHA-256 or better, but never for passwords. For signatures use ECDSA P-256, Ed25519 or RSA of at least 2048 bits. Never use MD5, SHA-1, DES or AES-ECB for security.
- **CRY-8 (MUST, review).** A maintained storage library may use its own encryption. Some, such as Hive (AES-CBC), hide data but don't show if it was changed, so never keep anything there that grants access.
- **CRY-3 (MUST, review).** Random values for security come from `Random.secure()`, never `Random()`.
- **CRY-4 (MUST, review).** Never reuse a nonce with the same AES-GCM key.
- **CRY-5 (MUST, review).** No secret or private keys in source code, assets or build settings. Create them on the device and keep them in the Keystore or Secure Enclave where possible. Public keys used only to check signatures may be built in.
- **CRY-6 (SHOULD, review).** Every key has a purpose, a replacement plan and a time when it is deleted.
- **CRY-7 (MUST, review).** Encoding (Base64) and plain hashing are not encryption.

---

## 11. Networking

**The platform HTTPS settings don't protect Dart traffic.** `dart:io`, which Dio and `http` use by default, isn't blocked from plain HTTP by iOS App Transport Security or Android's `usesCleartextTraffic`. Pins in Android's `network_security_config.xml` aren't applied to it either. Those settings still matter for WebViews and native SDKs, so set both.

```dart
import 'package:dio/dio.dart';

class HttpsOnlyInterceptor extends Interceptor {
  HttpsOnlyInterceptor(this.allowedHosts);

  final Set<String> allowedHosts;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final uri = options.uri;
    if (uri.scheme == 'https' && allowedHosts.contains(uri.host)) {
      return handler.next(options);
    }
    handler.reject(
      DioException(requestOptions: options, message: 'Blocked request URL'),
    );
  }
}
```

An interceptor doesn't see redirects, so also set `followRedirects: false` on this client.

- **NET-1 (MUST, test).** The shared client refuses any URL that isn't HTTPS on an allowed host.
- **NET-2 (MUST, review).** All requests our code makes go through the shared client. Separate clients, for example for files, follow the same rules. SDKs such as Firebase use their own; review them before adding (REL-7).
- **NET-3 (MUST, review).** Never accept invalid certificates, even in development. `badCertificateCallback` must not return `true`.
- **NET-11 (MUST, review).** A development build may allow a named local test server over plain HTTP. UAT and production builds never do.
- **NET-4 (MUST, test).** Every request has connect, send and receive time limits, plus a limit on total time.
- **NET-5 (SHOULD, test).** Limit the size of downloads and responses.
- **NET-6 (MUST, test).** Downloads that need redirects check scheme and host at every step.
- **NET-12 (MUST, review).** Long-lived connections follow the same rules: `wss` or HTTPS only, a limit on silence, a limit on message size, and closed at sign-out.
- **NET-7 (MUST, test).** Never send the access token to another host.
- **NET-8 (SHOULD, review).** Consider certificate pinning for high-risk apps. Pin in the HTTP client that is really used, include a backup key, and test replacement before release. A bad pin locks everyone out.
- **NET-9 (ASK, backend).** The server checks permission on every request, including that the user owns the requested record.
- **NET-10 (ASK, backend).** The server limits request rates. Limits in the app only help usability.

**Working with the backend team**

- **API-1 (ASK, backend).** Agree a written contract (for example OpenAPI) before building the screen.
- **API-2 (ASK, backend).** Use one error format everywhere: a stable code, an HTTP status and a request ID.
- **API-3 (ASK, backend).** Breaking changes get a new version, since old app versions stay in use for months.
- **API-4 (ASK, backend).** Long lists are paged, with an agreed page size and end marker.
- **API-5 (MUST, test).** Unknown fields, codes and enum values never crash the app, and never grant access.

---

## 12. Input, files and sensitive actions

**Input**

- **INP-1 (MUST, test).** Check type, length and format where data enters the app. Reject wrong types instead of guessing.
- **INP-2 (ASK, backend).** The server validates everything again. It calculates results and permissions, and never accepts them from the app.
- **INP-3 (MUST, review).** Use parameters for SQL, never joined strings. Escape text placed in HTML.
- **INP-4 (MUST, review).** Native code validates what it receives over platform channels. Prefer generated typed channels such as Pigeon.
- **INP-5 (MUST, review).** Password and code fields turn off suggestions, autocorrect and keyboard learning. Allow paste and autofill, so password managers work.
- **INP-6 (MUST, test).** QR codes are treated like deep links (section 13).
- **INP-15 (SHOULD, review).** Keep regular expressions on user input simple and limit the input's length. Nested repeats such as `(a+)+` can freeze the app.

**Files**

- **INP-7 (MUST, test).** Allow only the file types and sizes needed. Check the first bytes, not only the extension.
- **INP-8 (MUST, test).** Clean file names: no paths, control characters or hidden direction characters. Don't overwrite existing files.
- **INP-9 (ASK, backend).** The server validates and scans uploads again.
- **INP-10 (SHOULD, test).** Remove location data from photos before upload unless it is needed.
- **INP-16 (MUST, review).** Photos or scans of sensitive documents taken in the app never go to the gallery, and the app's copy is deleted after upload.

**Actions that must happen once**, such as submitting a form, sending a request or deleting an account:

- **INP-11 (MUST, test).** Ignore a second tap while the first is running.
- **INP-12 (ASK, backend).** Send a unique key with the action and reuse it on retry, so the server does it once.
- **INP-13 (MUST, test).** After a timeout the result is unknown. Don't show failure and don't send again automatically; check the status, or tell the user it is being confirmed.
- **INP-14 (MUST, test).** Show success only after the server confirms it, never from a redirect or a local step.

---

## 13. Routing, deep links and notifications

Hiding a button protects nothing. Every screen goes through one guard. This example uses `go_router`; any router with one central guard works.

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

abstract interface class SessionState implements Listenable {
  bool get isSignedIn;
  bool get isLocked;
  bool get needsPin;
}

const publicRoutes = {'/splash', '/sign-in', '/help'};
const signedOutOnlyRoutes = {'/sign-in'};

String? guard(SessionState session, String? route) {
  if (!session.isSignedIn) {
    return publicRoutes.contains(route) ? null : '/sign-in';
  }
  if (session.needsPin) return route == '/set-pin' ? null : '/set-pin';
  if (session.isLocked) return route == '/unlock' ? null : '/unlock';

  const finishedSteps = {'/set-pin', '/unlock', ...signedOutOnlyRoutes};
  return finishedSteps.contains(route) ? '/home' : null;
}

GoRouter buildRouter(SessionState session, List<RouteBase> routes) => GoRouter(
  initialLocation: '/splash',
  overridePlatformDefaultLocation: true,
  refreshListenable: session,
  redirect: (context, state) => guard(session, state.fullPath),
  errorBuilder: (context, state) => const NotFoundScreen(),
  routes: routes,
);
```

- **NAV-1 (MUST, test).** Deny by default. List public routes; everything else needs sign-in, so a forgotten route is protected. An app with no accounts still uses the guard for its other rules.
- **NAV-2 (MUST, test).** Check in this order: device integrity, sign-in, PIN setup, app lock, role, onboarding. Skip those the app doesn't have.
- **NAV-3 (SHOULD, review).** The guard reads state already in memory. Load it on the splash screen first.
- **NAV-4 (MUST, test).** Steps that depend on an earlier check, such as "change PIN", need a one-time grant that the guard uses up.
- **NAV-5 (MUST, review).** `Navigator.push` bypasses the guard. Don't use it for protected screens.
- **NAV-6 (MUST, test).** Sign-out clears the navigation stack.
- **NAV-7 (MUST, review).** Route parameters and `extra` are for display. Anything that grants access is read again from its source.

**Deep links**

Flutter handles deep links **by default** since 3.27, even if you wrote no code for them.

- **NAV-8 (MUST, review).** If you don't need deep links, turn them off: `flutter_deeplinking_enabled` = `false` in the Android manifest and `FlutterDeepLinkingEnabled` = `NO` in `Info.plist`.
- **NAV-9 (SHOULD, review).** Prefer Android App Links and iOS Universal Links. Any app can claim a custom scheme such as `myapp://`.
- **NAV-10 (MUST, test).** Map each allowed link to a route. Never pass a link straight to the router.
- **NAV-11 (MUST, test).** Links go through the guard and open screens. They never submit, delete, consent or sign out by themselves.
- **NAV-12 (MUST, review).** No lasting secrets in links. Codes in links are single-use and short-lived.

**Notifications**

- **NAV-13 (MUST, test).** A notification's target follows the same rules as a deep link.
- **NAV-14 (ASK, backend).** No sensitive data in notification text; it shows on the lock screen.
- **NAV-15 (MUST, test).** A silent notification may refresh data but never performs an action.
- **NAV-16 (MUST, test).** Link push tokens to a user only after sign-in, and remove them at sign-out.
- **NAV-17 (MUST, review).** Background code checks that the session is still valid before working.

---

## 14. Screens and platform settings

**Screens**

- **PLT-1 (SHOULD, review).** Block screenshots on screens showing secrets or sensitive data. Android uses `FLAG_SECURE`. iOS has no direct equivalent, so hide content while recording.
- **PLT-2 (SHOULD, test).** Hide sensitive content in the app switcher.
- **PLT-3 (SHOULD, review).** On Android, protect buttons that approve something sensitive from other apps drawing over them.
- **PLT-4 (SHOULD, review).** Clear passwords and codes from memory when the screen closes, as far as Dart allows.

**Android**

- **PLT-5 (MUST, review).** Set `allowBackup="false"` **and** `dataExtractionRules` with `<device-transfer>` exclusions. On Android 12 and later, some phones still copy app data to a new phone with `allowBackup` off. Add `fullBackupContent` if older versions need backup rules.
- **PLT-6 (MUST, review).** `usesCleartextTraffic="false"`, and no user-installed certificates trusted in release.
- **PLT-7 (MUST, review).** Set `android:exported` on every component, and export only what is needed.
- **PLT-8 (MUST, review).** `PendingIntent`s are immutable unless they must change. `FileProvider` shares only the folders needed.
- **PLT-9 (SHOULD, CI).** Check the final merged manifest. Remove permissions that plug-ins add and the app doesn't use.
- **PLT-10 (SHOULD, review).** Set an empty `taskAffinity` on the main activity.

**iOS**

- **PLT-11 (MUST, review).** App Transport Security stays on. No `NSAllowsArbitraryLoads`.
- **PLT-12 (SHOULD, review).** Set file data protection.
- **PLT-13 (MUST, review).** Each permission text explains the real use. Remove those not used.
- **PLT-14 (MUST, review).** File sharing (`UIFileSharingEnabled`) stays off unless it is a feature.
- **PLT-15 (MUST, review).** App groups and shared Keychain groups hold only what an extension needs.

---

## 15. Module A: sign-in and sessions

Projects sign users in differently. **Only the sign-in step changes; everything after it is the same.** Each method ends with a session from *our* server, or from an identity provider our server trusts, and the rest of the app never knows which was used.

### 15.1 Choose the method

| Method                                                                        | Fits                                                                    | Section |
| ----------------------------------------------------------------------------- | ----------------------------------------------------------------------- | ------- |
| Central identity provider (IAM), such as Keycloak, Entra ID, Auth0 or Cognito | Organisations with their own accounts, or several apps sharing accounts | 15.4    |
| Username and password on our own server                                       | A single product with its own accounts                                  | 15.5    |
| Google, Microsoft, Apple or similar                                           | Users who already have those accounts                                   | 15.6    |
| One-time code by SMS or email                                                 | Quick sign-up, second step                                              | 15.7    |
| Passkey                                                                       | New apps that want strong sign-in without passwords                     | 15.8    |

Prefer an existing identity provider over building password handling. If an app offers several methods, all of 15.4 to 15.8 that apply must be followed.

### 15.2 Structure

Each method implements one interface. Adding a method adds a class and changes nothing else.

```dart
abstract interface class SignInMethod {
  Future<SignInResult> signIn();
  Future<void> signOut();
}

sealed class SignInResult {
  const SignInResult();
}

class SignedIn extends SignInResult {
  const SignedIn(this.tokens);
  final SessionTokens tokens;
}

class SignInCancelled extends SignInResult {
  const SignInCancelled();
}

class SignInFailed extends SignInResult {
  const SignInFailed(this.code);
  final SignInFailure code;
}

enum SignInFailure { invalidCredentials, tooManyAttempts, offline, unknown }

class SessionTokens {
  const SessionTokens({required this.accessToken, required this.refreshToken});
  final String accessToken;
  final String refreshToken;
}
```

- **AUTH-1 (SHOULD, review).** Only the sign-in feature knows the provider. No provider SDK types appear elsewhere.
- **AUTH-2 (MUST, review).** All methods hand their result to one session component, which stores tokens, loads the user and handles sign-out.
- **AUTH-3 (MUST, test).** A cancelled sign-in is not an error and leaves no partial session.

### 15.3 Rules for every method

**Tokens and sessions**

- **AUTH-4 (MUST, test).** Signed in means a valid session, never a stored flag, cached profile or finished screen.
- **AUTH-5 (ASK, backend).** Access tokens are short-lived (5 to 15 minutes is a good default). Refresh tokens are replaced on each use, and reuse of an old one ends the session.
- **AUTH-6 (MUST, review).** Tokens are kept in secure storage, and never in logs, links, analytics or a WebView.
- **AUTH-7 (MUST, test).** Refresh in one place, once at a time, while other requests wait. Retry each request once.
- **AUTH-8 (MUST, test).** A refused refresh ends the session. A network failure doesn't.
- **AUTH-9 (ASK, backend).** The server enforces roles and permissions on every request. The app uses them only to decide what to show.
- **AUTH-10 (MUST, review).** No client secret in the app. A mobile app can't keep one.

**Sign-out**

- **AUTH-11 (MUST, test).** Sign-out ends the server session, removes the push token, and clears tokens, cached data, memory state and WebView data. One failed step doesn't stop the rest.
- **AUTH-12 (MUST, test).** Where a provider SDK is used, sign-out also signs out of it, so the next user of a shared phone chooses an account.
- **AUTH-13 (MUST, test).** A new sign-in never shows the previous user's data.

**Accounts**

- **AUTH-14 (ASK, backend).** Limit attempts per account and per device or address.
- **AUTH-15 (ASK, backend).** Sign-in, sign-up and reset don't reveal whether an account exists.
- **AUTH-16 (ASK, backend).** Ask for sign-in again before sensitive changes, such as changing email, phone or password, or deleting the account.
- **AUTH-17 (ASK, backend).** Offer a second step, above all for Module E apps and administrators.
- **AUTH-18 (ASK, backend).** Tell users about new devices and changes to their account, and let them end other sessions.

**Biometrics** unlock a session or key already on the device. They are not a sign-in method on their own; see Module B.

### 15.4 Central identity provider (OAuth 2.0 and OpenID Connect)

- **IAM-1 (MUST, review).** Use the Authorization Code flow with PKCE (`S256`), through the system browser. Never use a WebView, the implicit flow or the password grant.
- **IAM-2 (MUST, test).** Check `state` on return and `nonce` in the ID token. Use a maintained library such as `flutter_appauth`.
- **IAM-3 (SHOULD, review).** Return to the app through a verified `https` link. A custom scheme is acceptable only with PKCE.
- **IAM-4 (ASK, backend).** Register exact redirect addresses, with no wildcards.
- **IAM-5 (ASK, backend).** The API validates the access token: signature, issuer, audience, expiry and scopes. With an identity provider like these, an ID token isn't used to call an API.
- **IAM-6 (SHOULD, review).** Request only the scopes needed.
- **IAM-7 (SHOULD, review).** On shared phones, use a private browser session or `prompt=login`, so saved browser cookies don't sign in the next person.

### 15.5 Username and password on our own server

The app's part is small; most of the risk is on the server, so send the server rules to the backend team early.

**App**

- **PWD-1 (MUST, review).** Send the password only over HTTPS, in the request body, and only to sign in, sign up or change it. Never store it, even encrypted, for "remember me". Keep the refresh token instead.
- **PWD-2 (MUST, review).** Hashing the password in the app doesn't replace HTTPS or server hashing. The hash simply becomes the password.
- **PWD-3 (SHOULD, review).** Set `autofillHints`, allow paste, and offer a "show password" button.
- **PWD-4 (MUST, test).** One message for a wrong username or a wrong password.

**Server**

- **PWD-5 (ASK, backend).** Store passwords with Argon2id, or scrypt or bcrypt, each with its own salt. Never plain SHA-256.
- **PWD-6 (ASK, backend).** At least 15 characters when the password is the only step, or 8 with a second step. Allow at least 64. Refuse known leaked passwords.
- **PWD-7 (ASK, backend).** No forced character mixes and no regular forced changes. Force a change only after a suspected leak.
- **PWD-8 (ASK, backend).** Reset links and codes are random, single-use and short-lived, and stored hashed.
- **PWD-9 (ASK, backend).** Changing or resetting a password ends the other sessions.
- **PWD-10 (ASK, backend).** Verify email or phone before trusting it for recovery.
- **PWD-11 (ASK, backend).** Slow down repeated failures instead of locking accounts permanently, or an attacker can lock users out.

### 15.6 Google, Microsoft, Apple and similar

```
App → provider sign-in → provider's proof → our server checks it → our own session → app
```

- **SOC-1 (MUST, review).** The app sends our server the provider's ID token or one-time code, never just a user ID or email. It uses the session our server returns, not the provider's token.
- **SOC-2 (ASK, backend).** The server checks signature, issuer, audience (our client IDs only), expiry, and the nonce when one was sent.
- **SOC-3 (ASK, backend).** A provider *access token* isn't proof of who the user is. It may have been issued to another app.
- **SOC-4 (ASK, backend).** Identify users by the provider's permanent ID, never by email. Emails change and can be reassigned.

| Provider  | Permanent ID                      | Watch for                                                                                                                                                                                  |
| --------- | --------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Google    | `sub`                           | For company-only access check the `hd` claim, not the email's domain.                                                                                                                    |
| Microsoft | `tid` + `oid`                 | `email` and `preferred_username` can change; never use them for access. Allow only the tenants you expect. For our own API, request a token for that API, not a Microsoft Graph token. |
| Apple     | `sub`                           | Name is sent only the first time, so save it then. Email may be a private relay address. Revoke the Apple tokens when the account is deleted.                                              |
| Others    | The provider's documented user ID | With no ID token, the server exchanges the code and asks the provider directly.                                                                                                            |

- **SOC-5 (ASK, backend).** Don't join accounts because the emails match. Link a new provider only after the user signs in to the existing account. Otherwise someone can prepare an account with a victim's email and wait.
- **SOC-6 (MUST, review).** Use the provider's official SDK or the system browser, never a WebView.
- **SOC-7 (SHOULD, review).** Ask only for basic profile and email. Request more when a feature needs it.
- **SOC-8 (SHOULD, review).** Use separate client IDs for development, test and production, tied to the app's ID and signing key.
- **SOC-9 (MUST, review).** On iOS, an app using a third-party login for its main account generally must also offer a privacy-friendly option such as Sign in with Apple. Check the current App Store guideline 4.8 and its exceptions before building the login.
- **SOC-10 (ASK, backend).** Decide what happens when a user loses the provider account, for example after leaving an organisation.
- **SOC-11 (MUST, review).** Leave a provider's login out of production builds until the backend team confirms SOC-2 to SOC-5. Without those checks, anyone could sign in as someone else.

**Managed sign-in services** such as Firebase Authentication check the provider for you.

- **SOC-12 (ASK, backend).** Our server checks the service's token with its official server library on every request. With Firebase, that is the Firebase ID token, which is made for this purpose.
- **SOC-13 (MUST, review).** If the app reads a managed database directly, its security rules deny by default, and are tested and reviewed like server code.

If a central identity provider is available, connect Google or Microsoft **to it** instead. The app then follows 15.4 only, and adding a provider needs no app release.

### 15.7 One-time codes

- **OTP-1 (ASK, backend).** The server creates and checks codes. The app never receives the expected value.
- **OTP-2 (ASK, backend).** At least 6 random digits, single-use, valid for 10 minutes at most, with few attempts.
- **OTP-3 (ASK, backend).** Limit sending per number, device and address. Attackers abuse SMS sending for money.
- **OTP-4 (ASK, backend).** Tie each code to one purpose and one session.
- **OTP-5 (SHOULD, review).** Use the system's code autofill. Don't request permission to read SMS.
- **OTP-6 (ASK, backend).** SMS can be intercepted or moved to another SIM. Don't use it alone for Module E apps.

### 15.8 Passkeys

- **KEY-1 (MUST, review).** Use the platform's passkey APIs through a maintained library.
- **KEY-2 (ASK, backend).** The server creates a new random challenge each time and checks the origin, signature and challenge with a standard WebAuthn library.
- **KEY-3 (ASK, backend).** Set up the domain association files for both platforms.
- **KEY-4 (ASK, backend).** Provide recovery that is as strong as the sign-in itself.

---

## 16. Modules B to F

### Module B: app lock, PIN and biometrics

- **LOCK-1 (MUST, test).** Lock on a cold start and after a short time in the background. 60 seconds is a good default. Use a clock that users can't change.
- **LOCK-2 (MUST, test).** Count failures inside the PIN check, not on the screen. The count survives restarts and clock changes.
- **LOCK-3 (MUST, test).** Too many failures end in full sign-in, not more tries.
- **LOCK-4 (MUST, review).** Never store the PIN or a plain hash of it. A slow hash alone isn't enough: a 4 to 6 digit PIN can be guessed offline. Tie the check to a hardware-backed key or the server.
- **LOCK-5 (MUST, test).** Changing the PIN or turning on biometrics needs the current PIN.
- **LOCK-6 (SHOULD, review).** `local_auth` returns only true or false, which a modified app can fake. For high-risk actions, use biometrics to unlock a hardware key that signs a server challenge. Agree the challenge with the backend team.
- **LOCK-7 (SHOULD, review).** That key becomes invalid when new biometrics are added to the phone.
- **LOCK-8 (SHOULD, test).** Apps showing sensitive data also lock after a time without touches while open. Agree the time with the product owner.

### Module C: device features and permissions

- **DEV-1 (SHOULD, review).** Ask when the feature is used, not at start-up. Explain why first.
- **DEV-2 (MUST, test).** Handle denied, permanently denied and limited access.
- **DEV-3 (SHOULD, review).** Prefer system pickers for photos, files and contacts. They need no broad permission.
- **DEV-4 (MUST, review).** Request location only while in use, and only as exact as needed.
- **DEV-5 (SHOULD, review).** Where false locations matter, check for them, but don't rely on it alone.
- **DEV-6 (MUST, test).** Before acting, check that the screen is still open and the app is in front.
- **DEV-7 (MUST, review).** Calls, messages and sharing open the system screen, filled in. The user confirms.

### Module D: web content

- **WEB-1 (SHOULD, review).** Open outside websites in the system browser. Use a WebView only for content you control.
- **WEB-2 (MUST, test).** Allow navigation only to listed origins. Block new windows.
- **WEB-3 (MUST, review).** JavaScript stays off unless needed.
- **WEB-4 (MUST, test).** A JavaScript bridge accepts messages only from the expected origin and main frame, checks each one, and never returns tokens.
- **WEB-5 (MUST, review).** Turn off file and content access. Turn off web debugging in release.
- **WEB-6 (MUST, test).** Clear cookies and web storage at sign-out.
- **WEB-7 (ASK, web).** Content you serve has a strict Content Security Policy.
- **WEB-8 (MUST, test).** If the app downloads web code and runs it, check it against a signature first, and refuse older versions.

### Module E: high-risk apps

- **RISK-1 (ASK, client).** An independent team tests the app and its API before the first release and after major changes. If it isn't done, the product owner accepts that in writing.
- **RISK-2 (ASK, backend).** Use Play Integrity and App Attest, checked by the server. Checks inside the app only slow attackers down.
- **RISK-3 (MUST, test).** A device check that can't run counts as failed. Decide in advance whether each result warns, limits or blocks.
- **RISK-4 (MUST, test).** Test device checks on real phones of both platforms. One wrong check can block every user.
- **RISK-5 (ASK, backend).** The server keeps an audit record of sensitive actions.
- **RISK-7 (ASK, client).** List the laws and standards that apply in the project guide, such as local data protection law.

### Module F: payments and purchases

- **PAY-1 (MUST, review).** Never handle or store card numbers. Use a certified payment provider's SDK or page.
- **PAY-2 (MUST, review).** Open payment pages with the provider's SDK or the system browser, not our own WebView. Bank approval pages (3-D Secure) come from too many addresses to list.
- **PAY-3 (MUST, test).** Show success only after our server confirms the payment, never from the return address.
- **PAY-4 (ASK, backend).** The server sets the price, and confirms every payment with the provider before giving anything.
- **PAY-5 (ASK, client).** Digital goods used in the app usually must be sold through Apple's and Google's own billing. Check the current store rules for each country first.
- **PAY-6 (ASK, client).** Confirm which payment standards apply, such as PCI DSS.

---

## 17. Accessibility, localisation and performance

- **UX-1 (MUST, test).** Controls have screen-reader labels and a touch area of at least 48 × 48.
- **UX-2 (SHOULD, test).** Screens work with large text. Contrast is at least 4.5:1 for normal text.
- **UX-3 (SHOULD, review).** Colour is never the only signal.
- **UX-4 (SHOULD, review).** User-facing text is in translation files, not in widgets. This is a MUST when more than one language is planned.
- **UX-5 (SHOULD, CI).** No language is missing keys.
- **UX-6 (SHOULD, review).** Use the shared design system instead of one-off widgets.
- **UX-7 (SHOULD, CI).** Set limits for start-up time, slow frames and app size, and measure on a low-cost phone in profile mode.
- **UX-8 (SHOULD, review).** Long lists build items lazily. Images are loaded at display size.
- **UX-9 (SHOULD, review).** Decide at project start whether the app supports dark theme, tablets and landscape. Test what you support, and lock what you don't.

---

## 18. Testing

| Type                      | Covers                                                     |
| ------------------------- | ---------------------------------------------------------- |
| Unit                      | Business rules, state objects, repositories, parsing       |
| Widget                    | Screens in each state, large text, long translations       |
| Architecture              | Import rules and file size                                 |
| Integration, real devices | Sign-in, storage, links, permissions, biometrics, WebViews |
| Release smoke test        | The final obfuscated build, on both platforms              |
| Upgrade                   | Installing over the previous release                       |

- **TEST-1 (MUST, review).** Every protection built into the app has a test that fails if it is removed. Where a test isn't possible, note how it was checked by hand.
- **TEST-2 (MUST, review).** Test the refusals that apply: signed out, expired, wrong role, unreadable storage, permission denied, double tap, late response.
- **TEST-3 (MUST, review).** A fix to logic or security starts with a test that fails without it. For layout fixes a test is optional.
- **TEST-4 (SHOULD, review).** Prefer simple fakes to mocks. Name tests after behaviour.
- **TEST-5 (SHOULD, CI).** Aim for 80% line coverage in business logic and close to 100% in security code. Coverage shows what wasn't tested, not that tests are good.
- **TEST-6 (SHOULD, review).** Fix or remove an unreliable test within a week. Never just re-run it.
- **TEST-7 (SHOULD, test).** Where the app depends on another team's API or SDK, keep an agreed sample of requests and replies and test against it, so a change on either side is noticed.

---

## 19. Build, dependencies and release

**Secrets and settings**

- **REL-1 (MUST, review).** No secrets in the app or in git. `--dart-define` values can be read from the finished app; they are settings, not secrets. A leaked secret is replaced, not only deleted.
- **REL-2 (SHOULD, CI).** Scan pull requests for secrets with a tool such as Gitleaks.
- **REL-3 (MUST, review).** Restrict Firebase and Maps keys to the app, and write Firebase security rules.
- **REL-4 (MUST, review).** Settings are read into one typed object. The release script or the app's start-up check refuses a build with a missing one; Flutter itself doesn't.
- **REL-5 (MUST, test).** Remote settings and feature flags are outside input. They can never turn off a protection.
- **REL-24 (MUST, review).** Development, test and production have separate app IDs, settings and servers. A production build never points to a test server.
- **REL-25 (SHOULD, review).** Decide the oldest Android and iOS versions supported, and review them yearly. Older systems no longer get security fixes. Keep the Android target version at what Google Play requires.

**Dependencies**

- **REL-6 (MUST, CI).** Commit `pubspec.lock`, and build with `flutter pub get --enforce-lockfile`. Fix the Flutter version.
- **REL-7 (SHOULD, review).** Before adding a package, check its need, maintainer, activity, licence, native code and permissions.
- **REL-8 (SHOULD, CI).** Check packages for known vulnerabilities, for example with `osv-scanner`, and review updates monthly.
- **REL-23 (MUST, review).** A known serious vulnerability that affects the app is fixed, or recorded as an exception with an expiry date.
- **REL-9 (SHOULD, review).** Forks and `dependency_overrides` have a written reason and an owner.
- **REL-10 (SHOULD, CI).** Fix CI actions to a commit SHA, set the Gradle wrapper checksum, and produce a software bill of materials for each release.

**Git and CI**

- **REL-11 (MUST, CI).** Every pull request passes format, analysis and tests, in CI or locally with the result noted. Protect main and release branches where the repository allows it.
- **REL-12 (SHOULD, review).** Pull requests are small and do one thing. They say what changed, why and how it was tested.
- **REL-13 (SHOULD, review).** Documentation changes with the code.
- **REL-22 (SHOULD, review).** Name branches `feature/<area>`, `bugfix/<area>`, `refactor/<area>` or `release/<version>`. Commit messages say what changed, as `type: message`.

**Release**

- **REL-14 (MUST, CI).** Build from a tag with a script, starting clean. Use `--obfuscate --split-debug-info`, and keep the symbols.
- **REL-15 (MUST, CI).** Never sign a release with the debug key. Signing keys stay outside git, with limited access, a backup and a named owner. Use Play App Signing.
- **REL-16 (MUST, review).** No test screens, server switches or debug tools in release code. Remove them; don't hide them.
- **REL-17 (ASK, backend).** Agree a minimum supported version, so an unsafe release can be retired, and what the app does when that check can't be reached.
- **REL-18 (SHOULD, review).** Release in stages. Agree the crash rate that stops a rollout.

**When something goes wrong**

- **REL-19 (SHOULD, review).** Name a security contact and a way to report problems.
- **REL-20 (ASK, client).** Agree fix times at project start. Suggested: critical 48 hours, high 7 days, medium 30 days, low next release.
- **REL-21 (SHOULD, review).** Write down how to end all sessions, replace keys, block a version and inform users. For Module E apps, practise it once.

---

## 20. Checklists

### Project start

- [ ] Modules chosen, project guide created, security owner named
- [ ] Data classified and threat model written
- [ ] Sign-in method chosen (15.1), and the ASK rules sent to the teams that own them
- [ ] Lints and architecture test running before the first feature; CI and secret scan where available
- [ ] Router guard, shared HTTP client, logger and error type in place
- [ ] Deep links configured or turned off
- [ ] Signing keys created, stored and backed up

### Pull request

**Security**

- [ ] Security-related changes were approved before they were made (section 3)
- [ ] New routes are protected unless deliberately public
- [ ] New input is validated, and new checks fail closed
- [ ] Nothing sensitive is stored in the wrong place, logged or put in a link
- [ ] Sign-out clears any new user data
- [ ] New permissions, packages and platform settings are needed and reviewed

**Quality**

- [ ] Each class has one responsibility, and existing shared code was reused
- [ ] Size limits are met
- [ ] Every comment in changed files follows section 6
- [ ] Loading, empty, error and offline states work
- [ ] Text is translated, and works with a screen reader and large text
- [ ] Tests cover success and refusal

### Release

- [ ] Built from a tag with the script, with production settings
- [ ] Release build tested on real Android and iOS phones, including an upgrade
- [ ] No debug tools, test accounts or development addresses
- [ ] Merged Android manifest and iOS permissions checked
- [ ] Known vulnerabilities in packages checked
- [ ] Exceptions reviewed; none expired
- [ ] Open ASK items reviewed, and their risks accepted
- [ ] Privacy forms match the app
- [ ] Module E: security test done, or its absence accepted in writing
- [ ] Symbols saved, staged rollout and stop rule agreed

---

## 21. Project guide

Each project keeps its own `docs/<project>_architecture_guide.md`. Start from a copy of this guide so the project team needs only one document, then:

1. Keep the rule IDs, so reviews mean the same thing in every project.
2. Remove the modules and sign-in methods the project doesn't use.
3. Name the real classes, limits and packages.
4. Add the project's own rules with their own prefix.
5. Record the general guide's version it is based on, and compare again when that changes.

Add this page to it:

```markdown
# Project facts: <project>

Guide version followed:
Security owner:
Modules used: A / B / C / D / E / F

## Sign-in
Method(s), provider, token lifetimes, who runs the server side:

## Data
| Data | Class | Where stored | How long kept |
|---|---|---|---|

## Main threats
| Threat | Protection | Test |
|---|---|---|

## Laws and standards

## Extra or stricter rules

## Answers from other teams
| ASK rule | Sent to | Answer | Date |
|---|---|---|---|

## Exceptions
| Rule | Reason | Risk | Approved by | Expires |
|---|---|---|---|---|

## Contacts and fix times
```

---

## 22. References

- [OWASP MASVS](https://mas.owasp.org/MASVS/) and [MASTG](https://mas.owasp.org/MASTG/): the mobile security standard and its tests
- [OWASP Cheat Sheets](https://cheatsheetseries.owasp.org/): password storage, sessions, authentication
- [RFC 8252](https://www.rfc-editor.org/rfc/rfc8252): OAuth for native apps. [RFC 9700](https://www.rfc-editor.org/rfc/rfc9700): OAuth security practice
- [NIST SP 800-63B-4](https://pages.nist.gov/800-63-4/sp800-63b.html): passwords and authenticators
- [Google: verify the ID token](https://developers.google.com/identity/gsi/web/guides/verify-google-id-token)
- [Microsoft: validate claims](https://learn.microsoft.com/en-us/entra/identity-platform/claims-validation)
- [Apple: App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) and [account deletion](https://developer.apple.com/help/app-review/guideline-reference/5-1-1-account-deletion/)
- [Android: backup rules](https://developer.android.com/identity/data/autobackup)

**How the sections map to OWASP MASVS**

| MASVS group | Sections                |
| ----------- | ----------------------- |
| Storage     | 9                       |
| Crypto      | 10                      |
| Auth        | 15, Module B            |
| Network     | 11                      |
| Platform    | 13, 14, Modules C and D |
| Code        | 6, 8, 12, 19            |
| Resilience  | Module E                |
| Privacy     | 9                       |
