import 'dart:developer' as developer;

class AppLogger {
  static void d(String message, {String tag = 'App'}) {
    developer.log(message, name: tag);
  }

  static void e(String message, {Object? error, StackTrace? stackTrace, String tag = 'App'}) {
    developer.log(
      message,
      name: tag,
      error: error,
      stackTrace: stackTrace,
      level: 1000,
    );
  }

  static void w(String message, {String tag = 'App'}) {
    developer.log(message, name: tag, level: 900);
  }
}
