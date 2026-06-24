// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'model_info.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ModelInfo _$ModelInfoFromJson(Map<String, dynamic> json) => ModelInfo(
  name: json['name'] as String,
  isActive: json['is_active'] as bool,
  device: json['device'] as String,
  numClasses: (json['num_classes'] as num?)?.toInt(),
);

Map<String, dynamic> _$ModelInfoToJson(ModelInfo instance) => <String, dynamic>{
  'name': instance.name,
  'is_active': instance.isActive,
  'device': instance.device,
  'num_classes': instance.numClasses,
};
