import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../utils/logger.dart';

/// Logs all Dio HTTP requests and responses to the debug console.
class ApiLoggingInterceptor extends Interceptor {
  static const _tag = 'API';
  static const _maxBodyLength = 800;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode) {
      final buffer = StringBuffer()
        ..writeln('→ ${options.method} ${_fullUrl(options)}');

      if (options.queryParameters.isNotEmpty) {
        buffer.writeln('  query: ${options.queryParameters}');
      }

      final body = _describeBody(options.data);
      if (body != null) {
        buffer.writeln('  body: $body');
      }

      AppLogger.d(buffer.toString().trimRight(), tag: _tag);
    }
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      final buffer = StringBuffer()
        ..writeln(
          '← ${response.statusCode} ${response.requestOptions.method} '
          '${_fullUrl(response.requestOptions)}',
        )
        ..writeln('  response: ${_truncate(_stringify(response.data))}');

      AppLogger.d(buffer.toString().trimRight(), tag: _tag);
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      final status = err.response?.statusCode;
      final buffer = StringBuffer()
        ..writeln(
          '✗ ${status ?? 'ERR'} ${err.requestOptions.method} '
          '${_fullUrl(err.requestOptions)}',
        )
        ..writeln('  error: ${err.message}');

      if (err.response?.data != null) {
        buffer.writeln(
          '  response: ${_truncate(_stringify(err.response!.data))}',
        );
      }

      AppLogger.e(buffer.toString().trimRight(), error: err, tag: _tag);
    }
    handler.next(err);
  }

  static String _fullUrl(RequestOptions options) {
    if (options.queryParameters.isEmpty) return options.uri.toString();
    return options.uri.replace(queryParameters: options.queryParameters).toString();
  }

  static String? _describeBody(Object? data) {
    if (data == null) return null;

    if (data is FormData) {
      final fields = data.fields.map((e) => '${e.key}=${e.value}').join(', ');
      final files = data.files
          .map((e) => '${e.key}=<file:${e.value.filename ?? 'unknown'}>')
          .join(', ');
      return [fields, files].where((s) => s.isNotEmpty).join('; ');
    }

    if (data is Map<String, dynamic>) {
      return _truncate(_stringify(_redactMap(data)));
    }

    return _truncate(data.toString());
  }

  static Map<String, dynamic> _redactMap(Map<String, dynamic> map) {
    return map.map((key, value) {
      if (key == 'image_base64' ||
          key == 'frame_data' ||
          key.contains('base64')) {
        final str = value?.toString() ?? '';
        return MapEntry(key, '<redacted ${str.length} chars>');
      }
      return MapEntry(key, value);
    });
  }

  static String _stringify(Object? data) {
    if (data == null) return 'null';
    if (data is Map || data is List) return data.toString();
    return data.toString();
  }

  static String _truncate(String text) {
    if (text.length <= _maxBodyLength) return text;
    return '${text.substring(0, _maxBodyLength)}… (${text.length} chars)';
  }
}
