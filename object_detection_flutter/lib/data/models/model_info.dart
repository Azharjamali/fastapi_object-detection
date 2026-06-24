import 'package:json_annotation/json_annotation.dart';

part 'model_info.g.dart';

@JsonSerializable()
class ModelInfo {
  const ModelInfo({
    required this.name,
    required this.isActive,
    required this.device,
    this.numClasses,
  });

  final String name;

  @JsonKey(name: 'is_active')
  final bool isActive;

  final String device;

  @JsonKey(name: 'num_classes')
  final int? numClasses;

  String get displayName => name;

  factory ModelInfo.fromJson(Map<String, dynamic> json) =>
      _$ModelInfoFromJson(json);

  Map<String, dynamic> toJson() => _$ModelInfoToJson(this);
}
