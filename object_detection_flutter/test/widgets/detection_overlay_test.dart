import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:object_detection_flutter/data/models/bounding_box.dart';
import 'package:object_detection_flutter/data/models/detection_object.dart';
import 'package:object_detection_flutter/data/models/detection_result.dart';
import 'package:object_detection_flutter/presentation/widgets/detection_overlay.dart';

void main() {
  group('OverlayTransform', () {
    test('scales bounding box to preview size', () {
      const transform = OverlayTransform(
        scaleX: 0.5,
        scaleY: 0.5,
        offsetX: 10,
        offsetY: 20,
      );

      const object = DetectionObject(
        label: 'person',
        confidence: 0.9,
        bbox: BoundingBox(x: 100, y: 200, width: 50, height: 80),
        color: '#FF3838',
      );

      final rect = transform.mapBoundingBox(object);
      expect(rect.left, 60);
      expect(rect.top, 120);
      expect(rect.width, 25);
      expect(rect.height, 40);
    });

    test('compute uses BoxFit.contain letterboxing for tall images', () {
      final transform = OverlayTransform.compute(
        previewWidth: 400,
        previewHeight: 600,
        imageWidth: 400,
        imageHeight: 800,
        fit: BoxFit.contain,
      );

      // Tall image: scaled to fit height, pillarboxed left/right.
      expect(transform.scaleX, closeTo(0.75, 0.01));
      expect(transform.scaleY, closeTo(0.75, 0.01));
      expect(transform.offsetX, closeTo(50, 0.01));
      expect(transform.offsetY, closeTo(0, 0.01));
    });

    test('compute uses BoxFit.cover cropping for wide preview', () {
      final transform = OverlayTransform.compute(
        previewWidth: 400,
        previewHeight: 800,
        imageWidth: 640,
        imageHeight: 480,
        fit: BoxFit.cover,
      );

      expect(transform.scaleX, greaterThan(0));
      expect(transform.scaleY, transform.scaleX);
    });
  });

  group('DetectionOverlayPainter', () {
    testWidgets('renders without error for empty detections', (tester) async {
      final result = DetectionResult(
        detections: const [],
        inferenceMs: 0,
        modelName: 'yolov8n',
        imageWidth: 640,
        imageHeight: 480,
        timestamp: DateTime.now().toUtc(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomPaint(
              painter: DetectionOverlayPainter(
                result: result,
                transform: OverlayTransform.compute(
                  previewWidth: 400,
                  previewHeight: 300,
                  imageWidth: 640,
                  imageHeight: 480,
                ),
              ),
              size: const Size(400, 300),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
