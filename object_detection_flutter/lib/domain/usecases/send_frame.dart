import '../../core/config/app_config.dart';
import '../../data/datasources/detection_ws_datasource.dart';

class SendFrame {
  SendFrame(this._wsService);

  final DetectionWebSocketService _wsService;

  void call(String base64Jpeg, {double? confidenceThreshold}) {
    _wsService.sendFrame(
      base64Jpeg,
      confidenceThreshold:
          confidenceThreshold ?? AppConfig.confidenceThreshold,
    );
  }
}
