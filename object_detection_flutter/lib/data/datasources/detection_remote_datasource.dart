import 'dart:io';

import '../../core/network/api_client.dart';
import '../models/detection_history.dart';
import '../models/detection_result.dart';
import '../models/health_response.dart';
import '../models/model_info.dart';

abstract class DetectionRemoteDataSource {
  Future<HealthResponse> getHealth();
  Future<DetectionResult> detectImage(
    File image, {
    double? confidence,
    String? clientId,
  });
  Future<DetectionResult> detectBase64(String base64, {double? confidence});
  Future<PaginatedHistory> getHistory({int page, int pageSize});
  Future<List<ModelInfo>> getModels();
  Future<void> switchModel(String modelName);
  Future<MetricsResponse> getMetrics();
}

class DetectionRemoteDataSourceImpl implements DetectionRemoteDataSource {
  DetectionRemoteDataSourceImpl(this._client);

  final DetectionApiClient _client;

  @override
  Future<HealthResponse> getHealth() => _client.getHealth();

  @override
  Future<DetectionResult> detectImage(
    File image, {
    double? confidence,
    String? clientId,
  }) =>
      _client.detectImage(image, confidence: confidence, clientId: clientId);

  @override
  Future<DetectionResult> detectBase64(String base64, {double? confidence}) =>
      _client.detectBase64(base64, confidence: confidence);

  @override
  Future<PaginatedHistory> getHistory({int page = 1, int pageSize = 20}) =>
      _client.getHistory(page: page, pageSize: pageSize);

  @override
  Future<List<ModelInfo>> getModels() => _client.getModels();

  @override
  Future<void> switchModel(String modelName) => _client.switchModel(modelName);

  @override
  Future<MetricsResponse> getMetrics() => _client.getMetrics();
}
