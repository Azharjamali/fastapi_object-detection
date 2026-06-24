import '../../data/datasources/detection_ws_datasource.dart';
import '../../data/models/ws_message.dart';

class ConnectDetectionStream {
  ConnectDetectionStream(this._wsService);

  final DetectionWebSocketService _wsService;

  Future<void> call() => _wsService.connect();

  Stream<WsEvent> get events => _wsService.events;

  Stream<WsConnectionState> get connectionState =>
      _wsService.connectionState;
}
