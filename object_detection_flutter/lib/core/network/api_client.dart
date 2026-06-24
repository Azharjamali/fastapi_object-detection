import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/api_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_logging_interceptor.dart';
import '../../core/utils/logger.dart';
import '../../data/models/api_response.dart';
import '../../data/models/detection_history.dart';
import '../../data/models/detection_result.dart';
import '../../data/models/health_response.dart';
import '../../data/models/model_info.dart';

class DetectionApiClient {
  DetectionApiClient({Dio? dio}) : _dio = dio ?? _createDio();

  static Dio _createDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
      ),
    );
    if (kDebugMode) {
      dio.interceptors.add(ApiLoggingInterceptor());
    }
    return dio;
  }

  final Dio _dio;

  void updateBaseUrl(String baseUrl) {
    _dio.options.baseUrl = baseUrl;
  }

  /// Dio on Android can throw when query values are numeric types with FormData.
  static Map<String, String> _queryParams(Map<String, dynamic> params) {
    return params.map((key, value) => MapEntry(key, value.toString()));
  }

  Future<HealthResponse> getHealth() async {
    return _get(
      ApiConstants.health,
      (json) => HealthResponse.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<DetectionResult> detectImage(
    File image, {
    double? confidence,
    String? clientId,
  }) async {
    const tag = 'Upload';
    final stopwatch = Stopwatch()..start();

    AppLogger.d('Reading image bytes from ${image.path}', tag: tag);
    final bytes = await image.readAsBytes();
    final filename = image.path.split('/').last;
    final resolvedName = filename.isNotEmpty ? filename : 'image.jpg';

    AppLogger.d(
      'Preparing multipart upload | file=$resolvedName | '
      'bytes=${bytes.length} (${(bytes.length / 1024).toStringAsFixed(1)} KB) | '
      'endpoint=${_dio.options.baseUrl}${ApiConstants.detectImage}',
      tag: tag,
    );

    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        bytes,
        filename: resolvedName,
      ),
    });

    try {
      AppLogger.d(
        'POST ${ApiConstants.detectImage} | '
        'confidence=$confidence | clientId=$clientId',
        tag: tag,
      );

      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.detectImage,
        data: formData,
        queryParameters: _queryParams({
          if (confidence != null) 'confidence_threshold': confidence,
          if (clientId != null) 'client_id': clientId,
        }),
        options: Options(
          sendTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 60),
        ),
      );

      stopwatch.stop();
      AppLogger.d(
        'Upload complete in ${stopwatch.elapsedMilliseconds}ms | '
        'status=${response.statusCode}',
        tag: tag,
      );

      final result = _parseResponse(
        response.data,
        (json) => DetectionResult.fromJson(json as Map<String, dynamic>),
      );

      AppLogger.d(
        'Parsed detection result | objects=${result.detections.length} | '
        'inference=${result.inferenceMs}ms',
        tag: tag,
      );

      return result;
    } on DioException catch (e) {
      stopwatch.stop();
      AppLogger.e(
        'Upload failed after ${stopwatch.elapsedMilliseconds}ms | '
        'type=${e.type} | status=${e.response?.statusCode}',
        error: e,
        tag: tag,
      );
      throw _mapDioError(e);
    } catch (e, stack) {
      stopwatch.stop();
      AppLogger.e(
        'Upload/parsing failed after ${stopwatch.elapsedMilliseconds}ms',
        error: e,
        stackTrace: stack,
        tag: tag,
      );
      if (e is AppException) rethrow;
      throw AppException(e.toString());
    }
  }

  Future<DetectionResult> detectBase64(
    String base64, {
    double? confidence,
  }) async {
    return _post(
      ApiConstants.detectBase64,
      {
        'image_base64': base64,
        if (confidence != null) 'confidence_threshold': confidence,
      },
      (json) => DetectionResult.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<PaginatedHistory> getHistory({
    int page = 1,
    int pageSize = 20,
  }) async {
    return _get(
      ApiConstants.detectHistory,
      (json) => PaginatedHistory.fromJson(json as Map<String, dynamic>),
      queryParameters: _queryParams({'page': page, 'page_size': pageSize}),
    );
  }

  Future<List<ModelInfo>> getModels() async {
    final models = await _get<List<dynamic>>(
      ApiConstants.models,
      (json) => json as List<dynamic>,
    );
    return models
        .map((e) => ModelInfo.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> switchModel(String modelName) async {
    await _post(
      ApiConstants.switchModel,
      {'model_name': modelName},
      (_) => null,
    );
  }

  Future<MetricsResponse> getMetrics() async {
    return _get(
      ApiConstants.metrics,
      (json) => MetricsResponse.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<T> _get<T>(
    String path,
    T Function(Object? json) parser, {
    Map<String, String>? queryParameters,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: queryParameters,
      );
      return _parseResponse(response.data, parser);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<T> _post<T>(
    String path,
    Map<String, dynamic> body,
    T Function(Object? json) parser,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        path,
        data: body,
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      return _parseResponse(response.data, parser);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  T _parseResponse<T>(
    Map<String, dynamic>? json,
    T Function(Object? json) parser,
  ) {
    if (json == null) {
      throw AppException('Empty response from server');
    }

    final wrapper = ApiResponse<T>.fromJson(json, parser);
    if (!wrapper.success || wrapper.data == null) {
      throw AppException(
        wrapper.message,
        statusCode: 400,
      );
    }
    return wrapper.data as T;
  }

  AppException _mapDioError(DioException e) {
    final statusCode = e.response?.statusCode;
    final data = e.response?.data;
    final baseUrl = _dio.options.baseUrl;
    String message = e.message ?? 'Network error';

    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout) {
      message =
          'Cannot reach server at $baseUrl. Check Settings → Server URL.';
    }

    if (e.type == DioExceptionType.unknown && e.error != null) {
      message = e.error.toString();
    }

    if (data is Map<String, dynamic>) {
      message = data['message'] as String? ??
          data['detail']?.toString() ??
          message;
    } else if (data is String && data.isNotEmpty) {
      message = data;
    }

    if (statusCode == 500) {
      message =
          'Server error during detection. Check that the backend model is loaded.';
    }

    return AppException(message, statusCode: statusCode);
  }
}
