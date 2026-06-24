import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/api_constants.dart';
import '../../core/errors/failure.dart';
import '../../core/utils/logger.dart';
import '../../data/models/detection_result.dart';
import '../providers/detection_provider.dart';
import '../widgets/detection_overlay.dart';

class GalleryDetectionScreen extends ConsumerStatefulWidget {
  const GalleryDetectionScreen({super.key});

  @override
  ConsumerState<GalleryDetectionScreen> createState() =>
      _GalleryDetectionScreenState();
}

class _GalleryDetectionScreenState
    extends ConsumerState<GalleryDetectionScreen> {
  static const _tag = 'Gallery';

  final _picker = ImagePicker();
  File? _imageFile;
  DetectionResult? _result;
  bool _loading = false;
  String? _error;

  void _log(String message) {
    if (kDebugMode) AppLogger.d(message, tag: _tag);
  }

  Future<void> _pickAndDetect() async {
    _log('Opening image picker…');
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) {
      _log('Picker cancelled — no image selected');
      return;
    }

    _log(
      'Image picked | path=${picked.path} | '
      'name=${picked.name} | mime=${picked.mimeType ?? 'unknown'}',
    );

    final file = File(picked.path);
    final exists = await file.exists();
    final sizeBytes = exists ? await file.length() : 0;
    _log('Local file | exists=$exists | size=${sizeBytes ~/ 1024} KB');

    if (!exists || sizeBytes == 0) {
      if (mounted) {
        setState(() {
          _error = 'Could not read the selected image file.';
          _loading = false;
        });
      }
      AppLogger.e('Image file missing or empty: ${picked.path}', tag: _tag);
      return;
    }

    setState(() {
      _imageFile = file;
      _loading = true;
      _error = null;
      _result = null;
    });

    _log(
      'Starting upload | server=${AppConfig.baseUrl}${ApiConstants.detectImage} | '
      'confidence=${AppConfig.confidenceThreshold} | clientId=${AppConfig.clientId}',
    );

    final stopwatch = Stopwatch()..start();
    try {
      final result = await ref.read(detectImageFileProvider)(file);
      stopwatch.stop();

      _log(
        'Detection success in ${stopwatch.elapsedMilliseconds}ms | '
        'objects=${result.detections.length} | '
        'inference=${result.inferenceMs.toStringAsFixed(1)}ms | '
        'model=${result.modelName} | '
        'image=${result.imageWidth}x${result.imageHeight}',
      );

      if (result.detections.isNotEmpty) {
        final labels = result.detections
            .map(
              (d) => '${d.label} ${(d.confidence * 100).toStringAsFixed(0)}%',
            )
            .join(', ');
        _log('Detections: $labels');
      } else {
        _log('No objects detected above confidence threshold');
      }

      if (mounted) {
        setState(() {
          _result = result;
          _loading = false;
        });
      }
    } on Failure catch (e) {
      stopwatch.stop();
      AppLogger.e(
        'Detection failed after ${stopwatch.elapsedMilliseconds}ms | '
        'status=${e is ServerFailure ? e.statusCode : 'n/a'} | '
        '${e.message}',
        tag: _tag,
      );
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    } catch (e, stack) {
      stopwatch.stop();
      AppLogger.e(
        'Unexpected detection error after ${stopwatch.elapsedMilliseconds}ms',
        error: e,
        stackTrace: stack,
        tag: _tag,
      );
      if (mounted) {
        setState(() {
          _error = 'Detection failed. Please try again.';
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gallery Detection')),
      body: Column(
        children: [
          Expanded(
            child: _imageFile == null
                ? const Center(child: Text('Pick an image to detect objects'))
                : LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(_imageFile!, fit: BoxFit.contain),
                          if (_result != null)
                            DetectionOverlay(
                              result: _result,
                              previewWidth: constraints.maxWidth,
                              previewHeight: constraints.maxHeight,
                              fit: BoxFit.contain,
                            ),
                          if (_loading)
                            const Center(child: CircularProgressIndicator()),
                        ],
                      );
                    },
                  ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          if (_result != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Inference: ${_result!.inferenceMs.toStringAsFixed(1)}ms  |  '
                'Objects: ${_result!.detections.length}  |  '
                'Model: ${_result!.modelName}',
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                onPressed: _loading ? null : _pickAndDetect,
                icon: const Icon(Icons.photo_library),
                label: const Text('Pick Image & Detect'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
