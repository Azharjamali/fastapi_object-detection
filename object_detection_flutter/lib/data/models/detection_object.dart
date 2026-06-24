import 'package:json_annotation/json_annotation.dart';

import 'bounding_box.dart';

part 'detection_object.g.dart';

@JsonSerializable()
class DetectionObject {
  const DetectionObject({
    required this.label,
    required this.confidence,
    required this.bbox,
    required this.color,
  });

  final String label;
  final double confidence;
  final BoundingBox bbox;
  final String color;

  factory DetectionObject.fromJson(Map<String, dynamic> json) =>
      _$DetectionObjectFromJson(json);

  Map<String, dynamic> toJson() => _$DetectionObjectToJson(this);
}
