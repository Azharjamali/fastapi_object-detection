// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'detection_history.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DetectionHistoryItem _$DetectionHistoryItemFromJson(
  Map<String, dynamic> json,
) => DetectionHistoryItem(
  id: (json['id'] as num).toInt(),
  timestamp: DateTime.parse(json['created_at'] as String),
  modelName: json['model_used'] as String,
  objectCount: (json['num_objects'] as num).toInt(),
  topLabel: json['top_label'] as String?,
  avgConfidence: (json['confidence_avg'] as num?)?.toDouble(),
  inferenceMs: (json['inference_ms'] as num).toDouble(),
  clientId: json['client_id'] as String?,
);

Map<String, dynamic> _$DetectionHistoryItemToJson(
  DetectionHistoryItem instance,
) => <String, dynamic>{
  'id': instance.id,
  'created_at': instance.timestamp.toIso8601String(),
  'model_used': instance.modelName,
  'num_objects': instance.objectCount,
  'top_label': instance.topLabel,
  'confidence_avg': instance.avgConfidence,
  'inference_ms': instance.inferenceMs,
  'client_id': instance.clientId,
};

PaginatedHistory _$PaginatedHistoryFromJson(Map<String, dynamic> json) =>
    PaginatedHistory(
      items: (json['items'] as List<dynamic>)
          .map((e) => DetectionHistoryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      page: (json['page'] as num).toInt(),
      pageSize: (json['page_size'] as num).toInt(),
      total: (json['total'] as num).toInt(),
      totalPages: (json['total_pages'] as num).toInt(),
    );

Map<String, dynamic> _$PaginatedHistoryToJson(PaginatedHistory instance) =>
    <String, dynamic>{
      'items': instance.items,
      'page': instance.page,
      'page_size': instance.pageSize,
      'total': instance.total,
      'total_pages': instance.totalPages,
    };

MetricsResponse _$MetricsResponseFromJson(Map<String, dynamic> json) =>
    MetricsResponse(
      avgInferenceMs: (json['avg_inference_ms'] as num).toDouble(),
      totalDetections: (json['total_detections'] as num).toInt(),
      totalFramesProcessed: (json['total_frames_processed'] as num).toInt(),
      activeModel: json['active_model'] as String?,
    );

Map<String, dynamic> _$MetricsResponseToJson(MetricsResponse instance) =>
    <String, dynamic>{
      'avg_inference_ms': instance.avgInferenceMs,
      'total_detections': instance.totalDetections,
      'total_frames_processed': instance.totalFramesProcessed,
      'active_model': instance.activeModel,
    };
