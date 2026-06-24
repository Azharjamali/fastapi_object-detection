import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/config/app_config.dart';
import '../../core/utils/camera_frame_encoder.dart';
import '../../core/utils/logger.dart';

class CameraFrameCaptureService extends ChangeNotifier {
  CameraController? _controller;
  DateTime? _lastFrameTime;
  bool _isEncoding = false;
  int _framesEncoded = 0;

  final _frameController = StreamController<String>.broadcast();

  Stream<String> get frames => _frameController.stream;
  CameraController? get controller => _controller;
  bool get isInitialized => _controller?.value.isInitialized ?? false;

  /// True when a controller exists and is safe to pass to [CameraPreview].
  bool get isPreviewReady =>
      _controller != null && _controller!.value.isInitialized;

  Future<void> initialize({
    CameraLensDirection direction = CameraLensDirection.back,
  }) async {
    await _releaseController();

    final status = await Permission.camera.request();
    if (!status.isGranted) {
      throw Exception('Camera permission denied');
    }

    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      throw Exception('No cameras available');
    }

    final camera = cameras.firstWhere(
      (c) => c.lensDirection == direction,
      orElse: () => cameras.first,
    );

    _controller = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: defaultTargetPlatform == TargetPlatform.android
          ? ImageFormatGroup.yuv420
          : ImageFormatGroup.bgra8888,
    );

    await _controller!.initialize();
    await _controller!.setFlashMode(FlashMode.off);

    final size = _controller!.value.previewSize;
    AppLogger.d(
      'Camera initialized: ${size?.width.toStringAsFixed(0)}x'
      '${size?.height.toStringAsFixed(0)}',
      tag: 'CAM',
    );
    notifyListeners();
  }

  Future<void> flipCamera() async {
    if (_controller == null) return;
    final current = _controller!.description.lensDirection;
    final newDirection = current == CameraLensDirection.back
        ? CameraLensDirection.front
        : CameraLensDirection.back;
    await initialize(direction: newDirection);
  }

  Future<void> startCapture() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      AppLogger.w('startCapture skipped — camera not initialized', tag: 'CAM');
      return;
    }
    if (_controller!.value.isStreamingImages) {
      AppLogger.d('Image stream already running', tag: 'CAM');
      return;
    }

    await _controller!.startImageStream(_onCameraImage);
    AppLogger.d('Image stream started (interval ${AppConfig.frameIntervalMs}ms)', tag: 'CAM');
  }

  Future<void> stopCapture() async {
    if (_controller?.value.isStreamingImages ?? false) {
      await _controller?.stopImageStream();
      AppLogger.d('Image stream stopped', tag: 'CAM');
    }
    _lastFrameTime = null;
    _isEncoding = false;
  }

  void _onCameraImage(CameraImage image) {
    if (_isEncoding) return;

    final now = DateTime.now();
    final interval = Duration(milliseconds: AppConfig.frameIntervalMs);
    if (_lastFrameTime != null && now.difference(_lastFrameTime!) < interval) {
      return;
    }

    _lastFrameTime = now;
    _isEncoding = true;

    CameraFrameEncoder.encodeCameraImage(image).then((base64) {
      _isEncoding = false;
      if (base64 != null && base64.isNotEmpty) {
        _framesEncoded++;
        if (_framesEncoded <= 3 || _framesEncoded % 30 == 0) {
          AppLogger.d(
            'Encoded frame #$_framesEncoded, base64 length: ${base64.length}',
            tag: 'CAM',
          );
        }
        _frameController.add(base64);
      } else {
        AppLogger.w('Frame encode returned null', tag: 'CAM');
      }
    }).catchError((Object e) {
      _isEncoding = false;
      AppLogger.e('Frame encode failed', error: e, tag: 'CAM');
    });
  }

  Future<void> toggleTorch() async {
    if (_controller == null) return;
    final current = _controller!.value.flashMode;
    await _controller!.setFlashMode(
      current == FlashMode.torch ? FlashMode.off : FlashMode.torch,
    );
  }

  Future<void> _releaseController() async {
    await stopCapture();
    final old = _controller;
    if (old == null) return;

    _controller = null;
    notifyListeners();
    await old.dispose();
  }

  @override
  void dispose() {
    unawaited(_releaseController());
    if (!_frameController.isClosed) {
      unawaited(_frameController.close());
    }
    super.dispose();
  }
}
