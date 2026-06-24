import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/network/network_info.dart';
import '../../core/utils/logger.dart';
import '../../data/datasources/detection_remote_datasource.dart';
import '../../data/datasources/detection_ws_datasource.dart';
import '../../data/models/detection_object.dart';
import '../../data/models/detection_result.dart';
import '../../data/models/ws_message.dart';
import '../../data/repositories/detection_repository_impl.dart';
import '../../domain/repositories/detection_repository.dart';
import '../../domain/usecases/connect_detection_stream.dart';
import '../../domain/usecases/detect_image_file.dart';
import '../../domain/usecases/get_available_models.dart';
import '../../domain/usecases/get_detection_history.dart';
import '../../domain/usecases/send_frame.dart';
import '../../domain/usecases/switch_model.dart';
import 'camera_provider.dart';

final networkInfoProvider = Provider<NetworkInfo>(
  (ref) => NetworkInfoImpl(Connectivity()),
);

final apiClientProvider = Provider<DetectionApiClient>((ref) {
  final client = DetectionApiClient();
  client.updateBaseUrl(AppConfig.baseUrl);
  return client;
});

final detectionRepositoryProvider = Provider<DetectionRepository>((ref) {
  return DetectionRepositoryImpl(
    remoteDataSource: DetectionRemoteDataSourceImpl(
      ref.watch(apiClientProvider),
    ),
  );
});

final wsServiceProvider = Provider<DetectionWebSocketService>((ref) {
  final service = DetectionWebSocketService(clientId: AppConfig.clientId);
  ref.onDispose(service.dispose);
  return service;
});

final cameraServiceProvider =
    ChangeNotifierProvider<CameraFrameCaptureService>((ref) {
  return CameraFrameCaptureService();
});

final connectDetectionStreamProvider = Provider<ConnectDetectionStream>(
  (ref) => ConnectDetectionStream(ref.watch(wsServiceProvider)),
);

final sendFrameProvider = Provider<SendFrame>(
  (ref) => SendFrame(ref.watch(wsServiceProvider)),
);

final detectImageFileProvider = Provider<DetectImageFile>(
  (ref) => DetectImageFile(ref.watch(detectionRepositoryProvider)),
);

final getDetectionHistoryProvider = Provider<GetDetectionHistory>(
  (ref) => GetDetectionHistory(ref.watch(detectionRepositoryProvider)),
);

final getAvailableModelsProvider = Provider<GetAvailableModels>(
  (ref) => GetAvailableModels(ref.watch(detectionRepositoryProvider)),
);

final switchModelProvider = Provider<SwitchModel>(
  (ref) => SwitchModel(ref.watch(detectionRepositoryProvider)),
);

final connectionStateProvider =
    StateProvider<WsConnectionState>((_) => WsConnectionState.disconnected);

final latestDetectionProvider =
    StateProvider<DetectionResult?>((_) => null);

final fpsProvider = StateProvider<double>((_) => 0.0);

final detectedObjectsProvider =
    StateProvider<List<DetectionObject>>((_) => []);

final isOnlineProvider = StateProvider<bool>((_) => true);

final activeModelProvider = StateProvider<String>((_) => 'yolov8n');

class LiveDetectionState {
  const LiveDetectionState({
    this.isRunning = false,
    this.isFrozen = false,
    this.warningMessage,
    this.errorMessage,
  });

  final bool isRunning;
  final bool isFrozen;
  final String? warningMessage;
  final String? errorMessage;

  LiveDetectionState copyWith({
    bool? isRunning,
    bool? isFrozen,
    String? warningMessage,
    String? errorMessage,
    bool clearWarning = false,
    bool clearError = false,
  }) {
    return LiveDetectionState(
      isRunning: isRunning ?? this.isRunning,
      isFrozen: isFrozen ?? this.isFrozen,
      warningMessage:
          clearWarning ? null : (warningMessage ?? this.warningMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class LiveDetectionController extends StateNotifier<LiveDetectionState> {
  LiveDetectionController(this._ref) : super(const LiveDetectionState());

  final Ref _ref;
  final Set<String> _seenLabels = {};

  StreamSubscription<WsConnectionState>? _connectionSub;
  StreamSubscription<WsEvent>? _eventsSub;
  StreamSubscription<String>? _framesSub;
  bool _started = false;
  bool _isStopped = false;
  int _framesSent = 0;

  Future<void> start() async {
    if (_started) return;
    _isStopped = false;
    _framesSent = 0;

    final camera = _ref.read(cameraServiceProvider);
    final ws = _ref.read(wsServiceProvider);

    try {
      // 1. Camera first — preview must be ready before streaming frames.
      await camera.initialize();
      if (_isStopped) return;

      // 2. WebSocket — wait until channel.ready inside connect().
      await ws.connect();
      if (_isStopped) return;

      _ref.read(connectionStateProvider.notifier).state = ws.currentState;

      // 3. Wire listeners before starting the frame stream.
      await _connectionSub?.cancel();
      await _eventsSub?.cancel();
      await _framesSub?.cancel();

      _connectionSub = ws.connectionState.listen((connectionState) {
        if (_isStopped) return;
        _ref.read(connectionStateProvider.notifier).state = connectionState;
      });

      _eventsSub = ws.events.listen(_handleWsEvent);

      _framesSub = camera.frames.listen((base64) {
        if (_isStopped || state.isFrozen) return;
        if (ws.currentState != WsConnectionState.connected) return;

        _framesSent++;
        if (_framesSent <= 3 || _framesSent % 30 == 0) {
          AppLogger.d(
            'Sending frame #$_framesSent, base64 length: ${base64.length}',
            tag: 'FRAME',
          );
        }
        ws.sendFrame(
          base64,
          confidenceThreshold: AppConfig.confidenceThreshold,
        );
      });

      // 4. Start image stream — this drives the frame loop.
      await camera.startCapture();
      if (_isStopped) return;

      state = state.copyWith(isRunning: true, clearError: true);
      _started = true;
      AppLogger.d('Live detection started', tag: 'Live');
    } catch (e) {
      if (_isStopped) return;
      AppLogger.e('Live detection start failed', error: e, tag: 'Live');
      state = state.copyWith(errorMessage: e.toString());
    }
  }

  void _handleWsEvent(WsEvent event) {
    if (_isStopped) return;

    switch (event) {
      case WsDetectionEvent(:final result, :final fps):
        _ref.read(latestDetectionProvider.notifier).state = result;
        _ref.read(fpsProvider.notifier).state = fps;
        _ref.read(detectedObjectsProvider.notifier).state = result.detections;
        _ref.read(activeModelProvider.notifier).state = result.modelName;
        AppLogger.d(
          'Detection received: ${result.detections.length} objects, '
          '${result.inferenceMs.toStringAsFixed(0)}ms',
          tag: 'WS',
        );

        for (final obj in result.detections) {
          _seenLabels.add(obj.label);
        }

      case WsErrorEvent(:final message, :final code):
        if (_isStopped) return;
        if (code == 400) {
          return;
        }
        if (code == 408) {
          state = state.copyWith(
            warningMessage: 'Inference timeout — skipping frame',
          );
          return;
        }
        if (code == 429) {
          AppConfig.frameIntervalMs =
              (AppConfig.frameIntervalMs + 50).clamp(50, 500);
          AppConfig.saveFrameIntervalMs(AppConfig.frameIntervalMs);
          state = state.copyWith(
            warningMessage:
                'Rate limited — slowing to ${AppConfig.frameIntervalMs}ms',
          );
          return;
        }
        if (code == 500) {
          state = state.copyWith(errorMessage: message);
        }

      case WsConfigAckEvent(:final model):
        if (_isStopped) return;
        _ref.read(activeModelProvider.notifier).state = model;

      case WsPongEvent():
      case WsDisconnectedEvent():
        break;
    }
  }

  Future<void> stop() async {
    _isStopped = true;
    _started = false;
    await _connectionSub?.cancel();
    await _eventsSub?.cancel();
    await _framesSub?.cancel();
    _connectionSub = null;
    _eventsSub = null;
    _framesSub = null;

    await _ref.read(cameraServiceProvider).stopCapture();
    await _ref.read(wsServiceProvider).disconnect();

    _ref.read(connectionStateProvider.notifier).state =
        WsConnectionState.disconnected;

    try {
      state = state.copyWith(isRunning: false);
    } on StateError {
      // Notifier already disposed during provider teardown.
    }
  }

  void toggleFreeze() {
    state = state.copyWith(isFrozen: !state.isFrozen);
  }

  Future<void> flipCamera() async {
    final camera = _ref.read(cameraServiceProvider);
    await camera.stopCapture();
    await camera.flipCamera();
    await camera.startCapture();
  }

  Future<void> toggleTorch() => _ref.read(cameraServiceProvider).toggleTorch();

  void updateConfig({String? model, double? confidence}) {
    if (model != null) {
      AppConfig.activeModel = model;
      _ref.read(activeModelProvider.notifier).state = model;
    }
    _ref.read(wsServiceProvider).sendConfig(
          model: model,
          confidenceThreshold: confidence,
          iouThreshold: AppConfig.iouThreshold,
        );
    if (confidence != null) {
      AppConfig.saveConfidenceThreshold(confidence);
    }
  }
}

final liveDetectionControllerProvider =
    StateNotifierProvider.autoDispose<LiveDetectionController, LiveDetectionState>(
  (ref) {
    final controller = LiveDetectionController(ref);
    ref.onDispose(controller.stop);
    return controller;
  },
);
