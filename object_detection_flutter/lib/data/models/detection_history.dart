import 'package:json_annotation/json_annotation.dart';

part 'detection_history.g.dart';

@JsonSerializable()
class DetectionHistoryItem {
  const DetectionHistoryItem({
    required this.id,
    required this.timestamp,
    required this.modelName,
    required this.objectCount,
    this.topLabel,
    this.avgConfidence,
    required this.inferenceMs,
    this.clientId,
  });

  final int id;

  @JsonKey(name: 'created_at')
  final DateTime timestamp;

  @JsonKey(name: 'model_used')
  final String modelName;

  @JsonKey(name: 'num_objects')
  final int objectCount;

  @JsonKey(name: 'top_label')
  final String? topLabel;

  @JsonKey(name: 'confidence_avg')
  final double? avgConfidence;

  @JsonKey(name: 'inference_ms')
  final double inferenceMs;

  @JsonKey(name: 'client_id')
  final String? clientId;

  factory DetectionHistoryItem.fromJson(Map<String, dynamic> json) =>
      _$DetectionHistoryItemFromJson(json);

  Map<String, dynamic> toJson() => _$DetectionHistoryItemToJson(this);
}

@JsonSerializable()
class PaginatedHistory {
  const PaginatedHistory({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
    required this.totalPages,
  });

  final List<DetectionHistoryItem> items;
  final int page;

  @JsonKey(name: 'page_size')
  final int pageSize;

  final int total;

  @JsonKey(name: 'total_pages')
  final int totalPages;

  factory PaginatedHistory.fromJson(Map<String, dynamic> json) =>
      _$PaginatedHistoryFromJson(json);

  Map<String, dynamic> toJson() => _$PaginatedHistoryToJson(this);
}

@JsonSerializable()
class MetricsResponse {
  const MetricsResponse({
    required this.avgInferenceMs,
    required this.totalDetections,
    required this.totalFramesProcessed,
    this.activeModel,
  });

  @JsonKey(name: 'avg_inference_ms')
  final double avgInferenceMs;

  @JsonKey(name: 'total_detections')
  final int totalDetections;

  @JsonKey(name: 'total_frames_processed')
  final int totalFramesProcessed;

  @JsonKey(name: 'active_model')
  final String? activeModel;

  factory MetricsResponse.fromJson(Map<String, dynamic> json) =>
      _$MetricsResponseFromJson(json);

  Map<String, dynamic> toJson() => _$MetricsResponseToJson(this);
}
