import 'dart:convert';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;

class ImageEncoder {
  static const int maxWidth = 640;
  static const int jpegQuality = 75;

  /// Converts a camera frame to a base64 JPEG string (no data: prefix).
  static Future<String?> cameraImageToBase64Jpeg(CameraImage image) async {
    try {
      img.Image? rgb;
      if (image.planes.length == 1) {
        rgb = _bgraToImage(image);
      } else {
        rgb = _yuv420ToImage(image);
      }
      if (rgb == null) return null;

      final resized = _resizeMaxWidth(rgb, maxWidth);
      final jpegBytes = img.encodeJpg(resized, quality: jpegQuality);
      return base64Encode(jpegBytes);
    } catch (_) {
      return null;
    }
  }

  /// Encodes raw image bytes (e.g. from gallery) to base64 JPEG.
  static String bytesToBase64Jpeg(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return base64Encode(bytes);

    final resized = _resizeMaxWidth(decoded, maxWidth);
    final jpegBytes = img.encodeJpg(resized, quality: jpegQuality);
    return base64Encode(jpegBytes);
  }

  static img.Image _resizeMaxWidth(img.Image image, int maxW) {
    if (image.width <= maxW) return image;
    final ratio = maxW / image.width;
    final newHeight = (image.height * ratio).round();
    return img.copyResize(image, width: maxW, height: newHeight);
  }

  static img.Image? _yuv420ToImage(CameraImage image) {
    if (image.planes.length < 3) return null;

    final width = image.width;
    final height = image.height;
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];

    final out = img.Image(width: width, height: height);

    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final yIndex = y * yPlane.bytesPerRow + x;
        final uvIndex = (y ~/ 2) * uPlane.bytesPerRow + (x ~/ 2);

        final yVal = yPlane.bytes[yIndex];
        final uVal = uPlane.bytes[uvIndex];
        final vVal = vPlane.bytes[uvIndex];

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

  static img.Image? _bgraToImage(CameraImage image) {
    if (image.planes.isEmpty) return null;

    final plane = image.planes[0];
    final width = image.width;
    final height = image.height;
    final out = img.Image(width: width, height: height);

    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final offset = y * plane.bytesPerRow + x * 4;
        if (offset + 3 >= plane.bytes.length) continue;
        final b = plane.bytes[offset];
        final g = plane.bytes[offset + 1];
        final r = plane.bytes[offset + 2];
        out.setPixelRgb(x, y, r, g, b);
      }
    }

    return out;
  }
}
