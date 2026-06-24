import 'dart:io';

import '../../data/models/detection_history.dart';
import '../../data/models/detection_result.dart';
import '../../data/models/health_response.dart';
import '../../data/models/model_info.dart';

abstract class DetectionRepository {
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
