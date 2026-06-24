import 'detection_result.dart';

enum WsMessageType {
  detection,
  error,
  pong,
  configAck,
  unknown,
}

enum WsConnectionState {
  connecting,
  connected,
  reconnecting,
  disconnected,
  error,
}

sealed class WsEvent {
  const WsEvent();
}

class WsDetectionEvent extends WsEvent {
  const WsDetectionEvent({required this.result, required this.fps});

  final DetectionResult result;
  final double fps;
}

class WsErrorEvent extends WsEvent {
  const WsErrorEvent({required this.message, this.code});

  final String message;
  final int? code;
}

class WsPongEvent extends WsEvent {
  const WsPongEvent({required this.serverTime});

  final DateTime serverTime;
}

class WsConfigAckEvent extends WsEvent {
  const WsConfigAckEvent({required this.model, required this.message});

  final String model;
  final String message;
}

class WsDisconnectedEvent extends WsEvent {
  const WsDisconnectedEvent();
}

class WsMessageParser {
  static WsEvent? parse(Map<String, dynamic> json) {
    final type = json['type'] as String?;
    switch (type) {
      case 'detection':
        final data = json['data'] as Map<String, dynamic>?;
        if (data == null) return null;
        return WsDetectionEvent(
          result: DetectionResult.fromJson(data),
          fps: (json['fps'] as num?)?.toDouble() ?? 0.0,
        );
      case 'error':
        return WsErrorEvent(
          message: json['message'] as String? ?? 'Unknown error',
          code: json['code'] as int?,
        );
      case 'pong':
        final serverTime = json['server_time'] as String?;
        return WsPongEvent(
          serverTime: serverTime != null
              ? DateTime.parse(serverTime)
              : DateTime.now().toUtc(),
        );
      case 'config_ack':
        return WsConfigAckEvent(
          model: json['model'] as String? ?? '',
          message: json['message'] as String? ?? '',
        );
      default:
        return null;
    }
  }
}
