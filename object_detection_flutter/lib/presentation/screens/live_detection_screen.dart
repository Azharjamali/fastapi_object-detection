import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/errors/failure.dart';
import '../providers/detection_provider.dart';
import '../widgets/connection_status_banner.dart';
import '../widgets/detection_card.dart';
import '../widgets/detection_overlay.dart';
import '../widgets/fps_counter.dart';
import '../widgets/model_selector_dropdown.dart';

class LiveDetectionScreen extends ConsumerStatefulWidget {
  const LiveDetectionScreen({super.key});

  @override
  ConsumerState<LiveDetectionScreen> createState() =>
      _LiveDetectionScreenState();
}

class _LiveDetectionScreenState extends ConsumerState<LiveDetectionScreen> {
  List<String> _modelNames = [];
  final Set<String> _hapticLabels = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadModels();
      if (!mounted) return;
      await ref.read(liveDetectionControllerProvider.notifier).start();
    });
  }

  @override
  void dispose() {
    ref.read(liveDetectionControllerProvider.notifier).stop();
    super.dispose();
  }

  Future<void> _loadModels() async {
    try {
      final models = await ref.read(getAvailableModelsProvider)();
      if (mounted) {
        setState(() => _modelNames = models.map((m) => m.name).toList());
      }
    } catch (_) {
      if (mounted) {
        setState(() => _modelNames = ['yolov8n']);
      }
    }
  }

  void _onNewDetections() {
    final objects = ref.read(detectedObjectsProvider);
    for (final obj in objects) {
      if (_hapticLabels.add(obj.label)) {
        HapticFeedback.lightImpact();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(detectedObjectsProvider, (previous, next) {
      if (!mounted) return;
      _onNewDetections();
    });

    ref.listen(liveDetectionControllerProvider, (previous, next) {
      if (!mounted) return;
      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.errorMessage!)),
        );
      }
      if (next.warningMessage != null &&
          next.warningMessage != previous?.warningMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.warningMessage!),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    });

    final connectionState = ref.watch(connectionStateProvider);
    final detection = ref.watch(latestDetectionProvider);
    final fps = ref.watch(fpsProvider);
    final objects = ref.watch(detectedObjectsProvider);
    final activeModel = ref.watch(activeModelProvider);
    final liveState = ref.watch(liveDetectionControllerProvider);
    final cameraService = ref.watch(cameraServiceProvider);
    final camera = cameraService.controller;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Live Detection'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          ConnectionStatusBanner(state: connectionState),
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (cameraService.isPreviewReady && camera != null)
                  LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          CameraPreview(
                            camera,
                            key: ObjectKey(camera),
                          ),
                          DetectionOverlay(
                            result: detection,
                            previewWidth: constraints.maxWidth,
                            previewHeight: constraints.maxHeight,
                            fit: BoxFit.cover,
                          ),
                          if (liveState.isFrozen)
                            Container(
                              color: Colors.white24,
                              child: const Center(
                                child: Icon(
                                  Icons.pause_circle_filled,
                                  size: 64,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  )
                else
                  const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
              ],
            ),
          ),
          FpsCounter(
            fps: fps,
            inferenceMs: detection?.inferenceMs ?? 0,
            objectCount: objects.length,
            modelName: activeModel,
          ),
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              children: objects
                  .map((o) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: DetectionCard(object: o),
                      ))
                  .toList(),
            ),
          ),
          Container(
            color: Colors.black87,
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  onPressed: () => ref
                      .read(liveDetectionControllerProvider.notifier)
                      .flipCamera(),
                  icon: const Icon(Icons.flip_camera_ios, color: Colors.white),
                  tooltip: 'Flip Camera',
                ),
                IconButton(
                  onPressed: () => ref
                      .read(liveDetectionControllerProvider.notifier)
                      .toggleTorch(),
                  icon: const Icon(Icons.flashlight_on, color: Colors.white),
                  tooltip: 'Torch',
                ),
                IconButton(
                  onPressed: () => ref
                      .read(liveDetectionControllerProvider.notifier)
                      .toggleFreeze(),
                  icon: Icon(
                    liveState.isFrozen ? Icons.play_arrow : Icons.pause,
                    color: Colors.white,
                  ),
                  tooltip: 'Freeze Frame',
                ),
                IconButton(
                  onPressed: _showSettings,
                  icon: const Icon(Icons.settings, color: Colors.white),
                  tooltip: 'Settings',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showSettings() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => DetectionSettingsSheet(
        models: _modelNames,
        onApply: ({required confidence, model}) {
          ref.read(liveDetectionControllerProvider.notifier).updateConfig(
                model: model,
                confidence: confidence,
              );
          if (model != null) {
            ref.read(switchModelProvider)(model).then((_) {}).catchError((Object e) {
              if (mounted && e is Failure) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(e.message)),
                );
              }
            });
          }
        },
      ),
    );
  }
}
