import 'dart:developer' as developer;

class AppLogger {
  static void debug(String operation) =>
      developer.log(operation, name: 'AppLogger');
  static void info(String operation) =>
      developer.log(operation, name: 'AppLogger');
  static void warning(String operation) =>
      developer.log(operation, name: 'AppLogger', level: 900);
  static void error(String operation, {Object? error}) => developer.log(
    '$operation (${error.runtimeType})',
    name: 'AppLogger',
    level: 1000,
  );
}
