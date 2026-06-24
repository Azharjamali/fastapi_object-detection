class AppException implements Exception {
  AppException(this.message, {this.statusCode, this.code});

  final String message;
  final int? statusCode;
  final int? code;

  @override
  String toString() => 'AppException($statusCode/$code): $message';
}
