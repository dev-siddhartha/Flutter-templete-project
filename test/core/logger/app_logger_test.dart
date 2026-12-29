import 'package:flutter_template/core/utils/logger/app_logger.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => AppLogger.reporter = null);

  test('errors are reported by operation and type, never by message', () {
    final reported = <LoggedError>[];
    // This one happens before the reporter is ready.
    AppLogger.error(
      'App startup failed',
      error: StateError('user@example.com'),
    );
    AppLogger.reporter = reported.add;
    AppLogger.error('Refresh failed', error: const FormatException('secret'));
    AppLogger.warning('Offline');

    expect(
      [for (final error in reported) '${error.operation}: ${error.type}'],
      ['App startup failed: StateError', 'Refresh failed: FormatException'],
    );

    // Already sent: a new reporter must not receive them again.
    final later = <LoggedError>[];
    AppLogger.reporter = later.add;
    expect(later, isEmpty);
  });
}
