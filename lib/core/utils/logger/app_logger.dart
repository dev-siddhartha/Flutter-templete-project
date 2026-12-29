import 'dart:developer' as developer;

/// Holds the error's type, never its message, which can contain personal data.
class LoggedError {
  const LoggedError({
    required this.operation,
    required this.type,
    this.stack,
    this.fatal = false,
  });
  final String operation;
  final String type;
  final StackTrace? stack;
  final bool fatal;
}

class AppLogger {
  static const _maxWaiting = 20;
  static final List<LoggedError> _waiting = [];
  static void Function(LoggedError error)? _reporter;

  /// Receives every error, including those logged before it was set.
  static set reporter(void Function(LoggedError error)? reporter) {
    _reporter = reporter;
    if (reporter == null) return;
    final waiting = [..._waiting];
    _waiting.clear();
    waiting.forEach(reporter);
  }

  static void debug(String operation) =>
      developer.log(operation, name: 'AppLogger');
  static void info(String operation) =>
      developer.log(operation, name: 'AppLogger');
  static void warning(String operation) =>
      developer.log(operation, name: 'AppLogger', level: 900);

  /// Reported in release builds, so use [warning] for failures that are
  /// expected, such as being offline. [operation] must not hold personal data.
  static void error(
    String operation, {
    Object? error,
    StackTrace? stack,
    bool fatal = false,
  }) {
    final type = '${error.runtimeType}';
    developer.log('$operation ($type)', name: 'AppLogger', level: 1000);
    final logged = LoggedError(
      operation: operation,
      type: type,
      stack: stack,
      fatal: fatal,
    );
    final reporter = _reporter;
    if (reporter != null) {
      reporter(logged);
    } else if (_waiting.length < _maxWaiting) {
      _waiting.add(logged);
    }
  }
}
