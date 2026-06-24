// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'detection_object.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DetectionObject _$DetectionObjectFromJson(Map<String, dynamic> json) =>
    DetectionObject(
      label: json['label'] as String,
      confidence: (json['confidence'] as num).toDouble(),
      bbox: BoundingBox.fromJson(json['bbox'] as Map<String, dynamic>),
      color: json['color'] as String,
    );

Map<String, dynamic> _$DetectionObjectToJson(DetectionObject instance) =>
    <String, dynamic>{
      'label': instance.label,
      'confidence': instance.confidence,
      'bbox': instance.bbox,
      'color': instance.color,
    };
