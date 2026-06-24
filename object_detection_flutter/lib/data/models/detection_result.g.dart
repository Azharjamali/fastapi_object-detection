// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'detection_result.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DetectionResult _$DetectionResultFromJson(Map<String, dynamic> json) =>
    DetectionResult(
      detections: (json['detections'] as List<dynamic>)
          .map((e) => DetectionObject.fromJson(e as Map<String, dynamic>))
          .toList(),
      inferenceMs: (json['inference_ms'] as num).toDouble(),
      modelName: json['model_name'] as String,
      imageWidth: (json['image_width'] as num).toInt(),
      imageHeight: (json['image_height'] as num).toInt(),
      timestamp: DateTime.parse(json['timestamp'] as String),
    );

Map<String, dynamic> _$DetectionResultToJson(DetectionResult instance) =>
    <String, dynamic>{
      'detections': instance.detections,
      'inference_ms': instance.inferenceMs,
      'model_name': instance.modelName,
      'image_width': instance.imageWidth,
      'image_height': instance.imageHeight,
      'timestamp': instance.timestamp.toIso8601String(),
    };
