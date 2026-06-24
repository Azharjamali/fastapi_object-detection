import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models/detection_object.dart';
import '../../data/models/detection_result.dart';

/// Maps detection coordinates from server image space to on-screen pixels.
class OverlayTransform {
  const OverlayTransform({
    required this.scaleX,
    required this.scaleY,
    required this.offsetX,
    required this.offsetY,
  });

  final double scaleX;
  final double scaleY;
  final double offsetX;
  final double offsetY;

  /// Returns the rectangle where the image is actually drawn inside a container.
  static Rect displayRect({
    required double containerWidth,
    required double containerHeight,
    required int imageWidth,
    required int imageHeight,
    BoxFit fit = BoxFit.cover,
  }) {
    if (imageWidth == 0 || imageHeight == 0) {
      return Rect.fromLTWH(0, 0, containerWidth, containerHeight);
    }

    final imageW = imageWidth.toDouble();
    final imageH = imageHeight.toDouble();

    final scale = switch (fit) {
      BoxFit.cover => math.max(
        containerWidth / imageW,
        containerHeight / imageH,
      ),
      BoxFit.contain => math.min(
        containerWidth / imageW,
        containerHeight / imageH,
      ),
      _ => math.min(containerWidth / imageW, containerHeight / imageH),
    };

    final scaledW = imageW * scale;
    final scaledH = imageH * scale;
    final offsetX = (containerWidth - scaledW) / 2;
    final offsetY = (containerHeight - scaledH) / 2;

    return Rect.fromLTWH(offsetX, offsetY, scaledW, scaledH);
  }

  static OverlayTransform compute({
    required double previewWidth,
    required double previewHeight,
    required int imageWidth,
    required int imageHeight,
    BoxFit fit = BoxFit.cover,
  }) {
    final rect = displayRect(
      containerWidth: previewWidth,
      containerHeight: previewHeight,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
      fit: fit,
    );

    if (imageWidth == 0 || imageHeight == 0) {
      return const OverlayTransform(
        scaleX: 1,
        scaleY: 1,
        offsetX: 0,
        offsetY: 0,
      );
    }

    return OverlayTransform(
      scaleX: rect.width / imageWidth,
      scaleY: rect.height / imageHeight,
      offsetX: rect.left,
      offsetY: rect.top,
    );
  }

  Rect mapBoundingBox(DetectionObject object) {
    final bbox = object.bbox;
    return Rect.fromLTWH(
      bbox.x * scaleX + offsetX,
      bbox.y * scaleY + offsetY,
      bbox.width * scaleX,
      bbox.height * scaleY,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is OverlayTransform &&
        other.scaleX == scaleX &&
        other.scaleY == scaleY &&
        other.offsetX == offsetX &&
        other.offsetY == offsetY;
  }

  @override
  int get hashCode => Object.hash(scaleX, scaleY, offsetX, offsetY);
}

class DetectionOverlayPainter extends CustomPainter {
  DetectionOverlayPainter({required this.result, required this.transform});

  final DetectionResult? result;
  final OverlayTransform transform;

  Color _parseColor(String hex) {
    final cleaned = hex.replaceAll('#', '');
    if (cleaned.length == 6) {
      return Color(int.parse('FF$cleaned', radix: 16));
    }
    return Colors.red;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final detections = result?.detections ?? [];
    if (detections.isEmpty) return;

    for (final obj in detections) {
      final rect = transform.mapBoundingBox(obj);
      final color = _parseColor(obj.color);

      final boxPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;

      canvas.drawRect(rect, boxPaint);

      final label =
          '${obj.label} ${(obj.confidence * 100).toStringAsFixed(0)}%';
      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final labelHeight = textPainter.height + 8;
      final labelWidth = textPainter.width + 8;
      final labelTop = (rect.top - labelHeight).clamp(
        0.0,
        size.height - labelHeight,
      );

      final bgRect = Rect.fromLTWH(
        rect.left,
        labelTop,
        labelWidth,
        labelHeight,
      );

      canvas.drawRect(
        bgRect,
        Paint()..color = Colors.black.withValues(alpha: 0.6),
      );
      textPainter.paint(canvas, Offset(rect.left + 4, labelTop + 2));
    }
  }

  @override
  bool shouldRepaint(covariant DetectionOverlayPainter oldDelegate) {
    return oldDelegate.result != result || oldDelegate.transform != transform;
  }
}

class DetectionOverlay extends StatelessWidget {
  const DetectionOverlay({
    super.key,
    required this.result,
    required this.previewWidth,
    required this.previewHeight,
    this.fit = BoxFit.cover,
  });

  final DetectionResult? result;
  final double previewWidth;
  final double previewHeight;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final transform = OverlayTransform.compute(
      previewWidth: previewWidth,
      previewHeight: previewHeight,
      imageWidth: result?.imageWidth ?? 640,
      imageHeight: result?.imageHeight ?? 480,
      fit: fit,
    );

    return CustomPaint(
      size: Size(previewWidth, previewHeight),
      painter: DetectionOverlayPainter(result: result, transform: transform),
    );
  }
}
