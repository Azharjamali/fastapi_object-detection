import 'package:json_annotation/json_annotation.dart';

part 'health_response.g.dart';

@JsonSerializable()
class HealthResponse {
  const HealthResponse({
    required this.status,
    required this.modelLoaded,
    required this.modelName,
    required this.device,
    required this.numClasses,
    required this.activeWsConnections,
    required this.redisConnected,
    required this.databaseConnected,
  });

  final String status;

  @JsonKey(name: 'model_loaded')
  final bool modelLoaded;

  @JsonKey(name: 'model_name')
  final String modelName;

  final String device;

  @JsonKey(name: 'num_classes')
  final int numClasses;

  @JsonKey(name: 'active_ws_connections')
  final int activeWsConnections;

  @JsonKey(name: 'redis_connected')
  final bool redisConnected;

  @JsonKey(name: 'database_connected')
  final bool databaseConnected;

  factory HealthResponse.fromJson(Map<String, dynamic> json) =>
      _$HealthResponseFromJson(json);

  Map<String, dynamic> toJson() => _$HealthResponseToJson(this);
}
