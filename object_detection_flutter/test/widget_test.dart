import 'package:flutter_test/flutter_test.dart';
import 'package:object_detection_flutter/presentation/widgets/detection_overlay.dart';

void main() {
  test('OverlayTransform maps coordinates', () {
    const transform = OverlayTransform(
      scaleX: 2,
      scaleY: 2,
      offsetX: 0,
      offsetY: 0,
    );

    final transform2 = OverlayTransform.compute(
      previewWidth: 320,
      previewHeight: 240,
      imageWidth: 640,
      imageHeight: 480,
    );

    expect(transform2.scaleX, closeTo(0.5, 0.01));
    expect(transform.scaleX, 2);
  });
}
