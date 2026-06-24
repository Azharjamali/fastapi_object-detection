// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'health_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HealthResponse _$HealthResponseFromJson(Map<String, dynamic> json) =>
    HealthResponse(
      status: json['status'] as String,
      modelLoaded: json['model_loaded'] as bool,
      modelName: json['model_name'] as String,
      device: json['device'] as String,
      numClasses: (json['num_classes'] as num).toInt(),
      activeWsConnections: (json['active_ws_connections'] as num).toInt(),
      redisConnected: json['redis_connected'] as bool,
      databaseConnected: json['database_connected'] as bool,
    );

Map<String, dynamic> _$HealthResponseToJson(HealthResponse instance) =>
    <String, dynamic>{
      'status': instance.status,
      'model_loaded': instance.modelLoaded,
      'model_name': instance.modelName,
      'device': instance.device,
      'num_classes': instance.numClasses,
      'active_ws_connections': instance.activeWsConnections,
      'redis_connected': instance.redisConnected,
      'database_connected': instance.databaseConnected,
    };
