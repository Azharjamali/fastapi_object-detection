import 'dart:io';

import '../../core/errors/app_exception.dart';
import '../../core/errors/failure.dart';
import '../datasources/detection_remote_datasource.dart';
import '../models/detection_history.dart';
import '../models/detection_result.dart';
import '../models/health_response.dart';
import '../models/model_info.dart';
import '../../domain/repositories/detection_repository.dart';

class DetectionRepositoryImpl implements DetectionRepository {
  DetectionRepositoryImpl({
    required DetectionRemoteDataSource remoteDataSource,
  }) : _remote = remoteDataSource;

  final DetectionRemoteDataSource _remote;

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on AppException catch (e) {
      throw ServerFailure(e.message, statusCode: e.statusCode);
    } on FormatException catch (e) {
      throw ServerFailure('Invalid server response: ${e.message}');
    } catch (e) {
      final text = e.toString();
      if (text.contains('is not a subtype of')) {
        throw const ServerFailure(
          'Server response format mismatch. Update the app or check API version.',
        );
      }
      throw ServerFailure(text);
    }
  }

  @override
  Future<HealthResponse> getHealth() => _guard(_remote.getHealth);

  @override
  Future<DetectionResult> detectImage(
    File image, {
    double? confidence,
    String? clientId,
  }) =>
      _guard(() => _remote.detectImage(
            image,
            confidence: confidence,
            clientId: clientId,
          ));

  @override
  Future<DetectionResult> detectBase64(String base64, {double? confidence}) =>
      _guard(() => _remote.detectBase64(base64, confidence: confidence));

  @override
  Future<PaginatedHistory> getHistory({int page = 1, int pageSize = 20}) =>
      _guard(() => _remote.getHistory(page: page, pageSize: pageSize));

  @override
  Future<List<ModelInfo>> getModels() => _guard(_remote.getModels);

  @override
  Future<void> switchModel(String modelName) =>
      _guard(() => _remote.switchModel(modelName));

  @override
  Future<MetricsResponse> getMetrics() => _guard(_remote.getMetrics);
}
