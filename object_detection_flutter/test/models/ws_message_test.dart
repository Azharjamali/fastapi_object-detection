import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:object_detection_flutter/data/models/detection_result.dart';
import 'package:object_detection_flutter/data/models/ws_message.dart';

void main() {
  group('WsMessageParser', () {
    late Map<String, dynamic> fixture;

    setUp(() {
      final file = File('test/fixtures/detection_ws_message.json');
      fixture = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    });

    test('parses detection message from fixture', () {
      final event = WsMessageParser.parse(fixture);
      expect(event, isA<WsDetectionEvent>());

      final detection = event! as WsDetectionEvent;
      expect(detection.fps, closeTo(27.3, 0.01));
      expect(detection.result.modelName, 'yolov8n');
      expect(detection.result.detections.length, 2);
      expect(detection.result.detections.first.label, 'person');
      expect(detection.result.detections.first.confidence, closeTo(0.91, 0.001));
    });

    test('DetectionResult.fromJson matches backend shape', () {
      final data = fixture['data'] as Map<String, dynamic>;
      final result = DetectionResult.fromJson(data);

      expect(result.imageWidth, 640);
      expect(result.imageHeight, 480);
      expect(result.inferenceMs, closeTo(42.5, 0.01));
      expect(result.detections[1].bbox.width, 250.0);
      expect(result.detections[1].color, '#48F90A');
    });
  });
}
