import 'package:flutter/widgets.dart';
import 'package:flutter_template/core/services/device_integrity/device_integrity_service.dart';
import 'package:flutter_template/core/services/device_integrity/device_integrity_state.dart';
import 'package:flutter_template/core/services/device_integrity/device_security_result.dart';
import 'package:flutter_template/core/services/device_integrity/device_security_service.dart';
import 'package:flutter_template/core/services/device_integrity/security_event_reporter.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Security extends Mock implements DeviceSecurityService {}

class _Session extends Mock implements SessionStore {}

class _Reporter implements SecurityEventReporter {
  final events = <SecurityEvent>[];
  @override
  Future<void> report(SecurityEvent event) async => events.add(event);
}

const _clean = DeviceSecurityResult();
const _rooted = DeviceSecurityResult(risks: {DeviceRisk.rooted});
const _tampered = DeviceSecurityResult(risks: {DeviceRisk.tamperedApp});

void main() {
  late _Security security;
  late _Session session;
  late _Reporter reporter;
  late DeviceIntegrityState state;
  late DeviceIntegrityService service;

  setUp(() {
    security = _Security();
    session = _Session();
    reporter = _Reporter();
    state = DeviceIntegrityState();
    service = DeviceIntegrityService(security, state, session, reporter);
    when(() => session.isSignedIn).thenReturn(false);
  });

  void device(DeviceSecurityResult result) =>
      when(security.evaluate).thenAnswer((_) async => result);

  test('before the first check nothing is allowed', () {
    expect(state.signInAllowed, isFalse);
    expect(state.screenFor(signedIn: false), DeviceIntegrityScreen.blocked);
  });

  test('an unsafe device warns once and blocks signed-in users', () {
    state.update(_rooted);
    expect(state.signInAllowed, isFalse);
    expect(state.screenFor(signedIn: true), DeviceIntegrityScreen.blocked);
    expect(state.screenFor(signedIn: false), DeviceIntegrityScreen.warning);
    state.acceptWarning();
    expect(state.screenFor(signedIn: false), DeviceIntegrityScreen.none);
    expect(state.screenFor(signedIn: true), DeviceIntegrityScreen.blocked);
    expect(state.signInAllowed, isFalse);
  });

  test('a changed app blocks everyone, even after the warning', () {
    state
      ..update(_rooted)
      ..acceptWarning()
      ..update(_tampered);
    expect(state.screenFor(signedIn: false), DeviceIntegrityScreen.blocked);
    expect(state.screenFor(signedIn: true), DeviceIntegrityScreen.blocked);
  });

  test('reports the finding with what happened to the user', () async {
    device(_rooted);
    await service.checkAtLaunch();
    await service.reportLaunch();
    service.recheckInterval = Duration.zero;
    await service.recheck();
    expect(reporter.events, hasLength(1), reason: 'same finding again');

    when(() => session.isSignedIn).thenReturn(true);
    await service.recheck();
    device(_tampered);
    await service.recheck();
    expect(reporter.events.map((e) => e.outcome), [
      SecurityCheckOutcome.warned,
      SecurityCheckOutcome.blocked,
      SecurityCheckOutcome.blockedEveryone,
    ]);
    expect(reporter.events.first.trigger, SecurityCheckTrigger.launch);
    expect(reporter.events.last.trigger, SecurityCheckTrigger.resume);
  });

  test('a clean device reports nothing', () async {
    device(_clean);
    await service.checkAtLaunch();
    await service.reportLaunch();
    expect(reporter.events, isEmpty);
    expect(state.signInAllowed, isTrue);
  });

  testWidgets('checks again on resume, at most every 30 seconds', (
    tester,
  ) async {
    device(_clean);
    await service.checkAtLaunch();
    service.watchForeground();
    addTearDown(service.dispose);
    void resume() {
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }

    device(_rooted);
    resume();
    await tester.pump();
    expect(state.result, _clean);

    service.recheckInterval = Duration.zero;
    resume();
    await tester.pump();
    expect(state.result, _rooted);
  });
}
