import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../core/config/app_config.dart';
import '../../core/utils/logger.dart';
import '../models/ws_message.dart';

class DetectionWebSocketService {
  DetectionWebSocketService({required this.clientId});

  static const _tag = 'WS';

  final String clientId;

  final _eventController = StreamController<WsEvent>.broadcast();
  final _stateController = StreamController<WsConnectionState>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;

  WsConnectionState _state = WsConnectionState.disconnected;
  bool _userStopped = false;
  bool _isReplacingConnection = false;
  int _reconnectAttempt = 0;
  int _framesSent = 0;

  String? _pendingModel;
  double? _pendingIouThreshold;
  double? _pendingConfidenceThreshold;
  bool _resendModelOnConnect = false;

  Stream<WsEvent> get events => _eventController.stream;
  Stream<WsConnectionState> get connectionState => _stateController.stream;
  WsConnectionState get currentState => _state;

  Future<void> connect() async {
    _userStopped = false;
    await _connectInternal();
  }

  Future<void> _connectInternal() async {
    if (_userStopped) return;

    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    _setState(
      _reconnectAttempt > 0
          ? WsConnectionState.reconnecting
          : WsConnectionState.connecting,
    );

    try {
      _isReplacingConnection = true;
      await _subscription?.cancel();
      _subscription = null;
      try {
        await _channel?.sink.close();
      } catch (_) {}
      _channel = null;
      _isReplacingConnection = false;

      final uri = Uri.parse(AppConfig.detectionWsEndpoint(clientId));
      _log('Connecting to $uri');

      _channel = IOWebSocketChannel.connect(
        uri,
        pingInterval: const Duration(seconds: 20),
      );

      // Wait until the socket is actually open before sending config/frames.
      await _channel!.ready;

      _subscription = _channel!.stream.listen(
        _onMessage,
        onError: (Object error) {
          AppLogger.e('WebSocket stream error', error: error, tag: _tag);
          _handleDisconnect();
        },
        onDone: _handleDisconnect,
        cancelOnError: false,
      );

      _reconnectAttempt = 0;
      _setState(WsConnectionState.connected);
      _log('Connected');
      _sendInitialConfig();
    } catch (e) {
      _isReplacingConnection = false;
      AppLogger.e('WebSocket connect failed', error: e, tag: _tag);
      _setState(WsConnectionState.error);
      _scheduleReconnect();
    }
  }

  void _onMessage(dynamic message) {
    try {
      final raw = message as String;
      final json = jsonDecode(raw) as Map<String, dynamic>;
      _logIncoming(json);

      final event = WsMessageParser.parse(json);
      if (event != null) {
        _eventController.add(event);
      } else {
        _log('Unhandled message type: ${json['type']}');
      }
    } catch (e) {
      AppLogger.e('Failed to parse WS message', error: e, tag: _tag);
    }
  }

  void _handleDisconnect() {
    if (_userStopped || _isReplacingConnection) return;
    if (_state == WsConnectionState.reconnecting) return;

    _log('Connection lost — scheduling reconnect (attempt $_reconnectAttempt)');
    _setState(WsConnectionState.reconnecting);
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_userStopped || _reconnectTimer?.isActive == true) return;

    _reconnectAttempt++;
    final delaySeconds = [1, 2, 4, 8, 16, 30]
        .elementAt((_reconnectAttempt - 1).clamp(0, 5));

    _log('Reconnecting in ${delaySeconds}s (attempt $_reconnectAttempt)');
    _reconnectTimer = Timer(Duration(seconds: delaySeconds), () {
      _reconnectTimer = null;
      if (!_userStopped) {
        _connectInternal();
      }
    });
  }

  void sendFrame(String base64Jpeg, {double? confidenceThreshold}) {
    if (_channel == null) {
      _log('Frame skipped — channel is null', level: 'warn');
      return;
    }
    if (_state != WsConnectionState.connected) {
      _log('Frame skipped — state=${_state.name}', level: 'warn');
      return;
    }
    if (base64Jpeg.isEmpty) {
      _log('Frame skipped — empty base64', level: 'warn');
      return;
    }

    _framesSent++;
    _send({
      'type': 'frame',
      'frame_data': base64Jpeg,
      'confidence_threshold':
          confidenceThreshold ?? AppConfig.confidenceThreshold,
    });
  }

  void _sendInitialConfig() {
    _pendingModel ??= AppConfig.activeModel;
    _pendingIouThreshold ??= AppConfig.iouThreshold;
    _pendingConfidenceThreshold ??= AppConfig.confidenceThreshold;
    _resendModelOnConnect = true;
    _resendConfig(includeModel: true);
    _log('Config sent');
  }

  void sendConfig({
    String? model,
    double? iouThreshold,
    double? confidenceThreshold,
  }) {
    if (model != null) {
      _pendingModel = model;
      _resendModelOnConnect = true;
    }
    if (iouThreshold != null) _pendingIouThreshold = iouThreshold;
    if (confidenceThreshold != null) {
      _pendingConfidenceThreshold = confidenceThreshold;
    }

    if (_state != WsConnectionState.connected) {
      _log('Config queued (not connected): model=$model');
      return;
    }

    _resendConfig(includeModel: model != null);
  }

  void _resendConfig({bool includeModel = false}) {
    final payload = <String, dynamic>{'type': 'config'};

    if ((includeModel || _resendModelOnConnect) && _pendingModel != null) {
      payload['model'] = _pendingModel;
    }
    if (_pendingIouThreshold != null) {
      payload['iou_threshold'] = _pendingIouThreshold;
    }
    payload['confidence_threshold'] =
        _pendingConfidenceThreshold ?? AppConfig.confidenceThreshold;

    _send(payload);
  }

  void sendPing() {
    _send({'type': 'ping'});
  }

  void _send(Map<String, dynamic> payload) {
    if (_channel == null || _state != WsConnectionState.connected) return;

    try {
      _logOutgoing(payload);
      _channel!.sink.add(jsonEncode(payload));
    } catch (e) {
      AppLogger.e('Failed to send WS message', error: e, tag: _tag);
    }
  }

  Future<void> disconnect() async {
    _userStopped = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _log('Disconnecting…');

    _isReplacingConnection = true;
    await _subscription?.cancel();
    _subscription = null;
    try {
      await _channel?.sink.close();
    } catch (_) {}
    _channel = null;
    _isReplacingConnection = false;

    _setState(WsConnectionState.disconnected);
    _eventController.add(const WsDisconnectedEvent());
  }

  void _setState(WsConnectionState state) {
    if (_state != state) {
      _log('State: ${_state.name} → ${state.name}');
    }
    _state = state;
    _stateController.add(state);
  }

  void _logIncoming(Map<String, dynamic> json) {
    if (!kDebugMode) return;

    final type = json['type'] as String? ?? 'unknown';
    switch (type) {
      case 'detection':
        final data = json['data'] as Map<String, dynamic>?;
        final detections = data?['detections'] as List<dynamic>? ?? [];
        final labels = detections
            .map((d) => '${(d as Map)['label']} '
                '${(((d['confidence'] as num?) ?? 0) * 100).toStringAsFixed(0)}%')
            .join(', ');
        _log(
          '← detection | fps=${json['fps']} | '
          'inference=${data?['inference_ms']}ms | '
          'objects=${detections.length}'
          '${labels.isNotEmpty ? ' | [$labels]' : ''}',
        );
      case 'error':
        _log('← error | code=${json['code']} | ${json['message']}', level: 'warn');
      case 'pong':
        _log('← pong | server_time=${json['server_time']}');
      case 'config_ack':
        _log('← config_ack | model=${json['model']} | ${json['message']}');
        _resendModelOnConnect = false;
      default:
        _log('← $type | $json');
    }
  }

  void _logOutgoing(Map<String, dynamic> payload) {
    if (!kDebugMode) return;

    final type = payload['type'] as String? ?? 'unknown';
    switch (type) {
      case 'frame':
        final frameData = payload['frame_data'] as String? ?? '';
        _log(
          '→ frame #$_framesSent | '
          'jpeg=${frameData.length} chars | '
          'confidence=${payload['confidence_threshold']}',
        );
      case 'config':
        _log(
          '→ config | model=${payload['model']} | '
          'iou=${payload['iou_threshold']} | '
          'confidence=${payload['confidence_threshold']}',
        );
      case 'ping':
        _log('→ ping');
      default:
        _log('→ $type | ${_redactPayload(payload)}');
    }
  }

  Map<String, dynamic> _redactPayload(Map<String, dynamic> payload) {
    return payload.map((key, value) {
      if (key == 'frame_data' || key.contains('base64')) {
        final str = value?.toString() ?? '';
        return MapEntry(key, '<redacted ${str.length} chars>');
      }
      return MapEntry(key, value);
    });
  }

  void _log(String message, {String level = 'debug'}) {
    if (!kDebugMode) return;
    if (level == 'warn') {
      AppLogger.w(message, tag: _tag);
    } else {
      AppLogger.d(message, tag: _tag);
    }
  }

  void dispose() {
    disconnect();
    _eventController.close();
    _stateController.close();
  }
}
