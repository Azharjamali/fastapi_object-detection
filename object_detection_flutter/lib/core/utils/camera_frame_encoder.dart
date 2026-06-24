import 'dart:convert';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import 'logger.dart';

/// Encodes [CameraImage] frames to raw base64 JPEG (no data-URI prefix).
class CameraFrameEncoder {
  static const int maxWidth = 640;
  static const int jpegQuality = 75;

  static Future<String?> encodeCameraImage(
    CameraImage image, {
    int maxW = maxWidth,
    int quality = jpegQuality,
  }) async {
    try {
      final request = _EncodeRequest.fromCameraImage(image);
      final result = await compute(_encodeInIsolate, request.copyWith(
        maxWidth: maxW,
        jpegQuality: quality,
      ));
      return result;
    } catch (e, st) {
      AppLogger.e('CameraFrameEncoder failed', error: e, stackTrace: st, tag: 'CAM');
      return null;
    }
  }

  static String? _encodeInIsolate(_EncodeRequest request) {
    try {
      final rgb = request.isBgra
          ? _bgraToImage(request)
          : _yuv420ToImage(request);
      if (rgb == null) return null;

      final resized = _resizeMaxWidth(rgb, request.maxWidth);
      final jpegBytes = img.encodeJpg(resized, quality: request.jpegQuality);
      return base64Encode(jpegBytes);
    } catch (_) {
      return null;
    }
  }

  static img.Image _resizeMaxWidth(img.Image image, int maxW) {
    if (image.width <= maxW) return image;
    final ratio = maxW / image.width;
    final newHeight = (image.height * ratio).round();
    return img.copyResize(image, width: maxW, height: newHeight);
  }

  static img.Image? _yuv420ToImage(_EncodeRequest request) {
    if (request.planes.length < 3) return null;

    final width = request.width;
    final height = request.height;
    final yPlane = request.planes[0];
    final uPlane = request.planes[1];
    final vPlane = request.planes[2];
    final yRow = request.bytesPerRow[0];
    final uRow = request.bytesPerRow[1];

    final out = img.Image(width: width, height: height);

    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final yIndex = y * yRow + x;
        final uvIndex = (y ~/ 2) * uRow + (x ~/ 2);

        if (yIndex >= yPlane.length ||
            uvIndex >= uPlane.length ||
            uvIndex >= vPlane.length) {
          continue;
        }

        final yVal = yPlane[yIndex];
        final uVal = uPlane[uvIndex];
        final vVal = vPlane[uvIndex];

        final r = (yVal + 1.402 * (vVal - 128)).clamp(0, 255).toInt();
        final g = (yVal - 0.344136 * (uVal - 128) - 0.714136 * (vVal - 128))
            .clamp(0, 255)
            .toInt();
        final b = (yVal + 1.772 * (uVal - 128)).clamp(0, 255).toInt();

        out.setPixelRgb(x, y, r, g, b);
      }
    }

    return out;
  }

  static img.Image? _bgraToImage(_EncodeRequest request) {
    if (request.planes.isEmpty) return null;

    final plane = request.planes[0];
    final row = request.bytesPerRow[0];
    final width = request.width;
    final height = request.height;
    final out = img.Image(width: width, height: height);

    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final offset = y * row + x * 4;
        if (offset + 3 >= plane.length) continue;
        final b = plane[offset];
        final g = plane[offset + 1];
        final r = plane[offset + 2];
        out.setPixelRgb(x, y, r, g, b);
      }
    }

    return out;
  }
}

class _EncodeRequest {
  const _EncodeRequest({
    required this.width,
    required this.height,
    required this.planes,
    required this.bytesPerRow,
    required this.isBgra,
    required this.maxWidth,
    required this.jpegQuality,
  });

  final int width;
  final int height;
  final List<Uint8List> planes;
  final List<int> bytesPerRow;
  final bool isBgra;
  final int maxWidth;
  final int jpegQuality;

  factory _EncodeRequest.fromCameraImage(CameraImage image) {
    return _EncodeRequest(
      width: image.width,
      height: image.height,
      planes: image.planes.map((p) => Uint8List.fromList(p.bytes)).toList(),
      bytesPerRow: image.planes.map((p) => p.bytesPerRow).toList(),
      isBgra: image.planes.length == 1,
      maxWidth: CameraFrameEncoder.maxWidth,
      jpegQuality: CameraFrameEncoder.jpegQuality,
    );
  }

  _EncodeRequest copyWith({int? maxWidth, int? jpegQuality}) {
    return _EncodeRequest(
      width: width,
      height: height,
      planes: planes,
      bytesPerRow: bytesPerRow,
      isBgra: isBgra,
      maxWidth: maxWidth ?? this.maxWidth,
      jpegQuality: jpegQuality ?? this.jpegQuality,
    );
  }
}
