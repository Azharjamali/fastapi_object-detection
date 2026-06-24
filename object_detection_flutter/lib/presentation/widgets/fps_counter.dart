import 'package:flutter/material.dart';

class FpsCounter extends StatelessWidget {
  const FpsCounter({
    super.key,
    required this.fps,
    required this.inferenceMs,
    required this.objectCount,
    required this.modelName,
  });

  final double fps;
  final double inferenceMs;
  final int objectCount;
  final String modelName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: Colors.black87,
      child: Row(
        children: [
          Expanded(
            child: Text(
              'FPS: ${fps.toStringAsFixed(1)}  |  Inference: ${inferenceMs.toStringAsFixed(0)}ms',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              'Objects: $objectCount  |  Model: $modelName',
              textAlign: TextAlign.end,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
