import 'package:json_annotation/json_annotation.dart';

import 'detection_object.dart';

part 'detection_result.g.dart';

@JsonSerializable()
class DetectionResult {
  const DetectionResult({
    required this.detections,
    required this.inferenceMs,
    required this.modelName,
    required this.imageWidth,
    required this.imageHeight,
    required this.timestamp,
  });

  final List<DetectionObject> detections;

  @JsonKey(name: 'inference_ms')
  final double inferenceMs;

  @JsonKey(name: 'model_name')
  final String modelName;

  @JsonKey(name: 'image_width')
  final int imageWidth;

  @JsonKey(name: 'image_height')
  final int imageHeight;

  final DateTime timestamp;

  factory DetectionResult.fromJson(Map<String, dynamic> json) =>
      _$DetectionResultFromJson(json);

  Map<String, dynamic> toJson() => _$DetectionResultToJson(this);
}
