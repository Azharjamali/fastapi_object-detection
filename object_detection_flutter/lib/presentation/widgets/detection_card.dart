import 'package:flutter/material.dart';

import '../../data/models/detection_object.dart';

class DetectionCard extends StatelessWidget {
  const DetectionCard({super.key, required this.object});

  final DetectionObject object;

  Color _parseColor(String hex) {
    final cleaned = hex.replaceAll('#', '');
    if (cleaned.length == 6) {
      return Color(int.parse('FF$cleaned', radix: 16));
    }
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final color = _parseColor(object.color);
    final pct = (object.confidence * 100).toStringAsFixed(0);

    return Chip(
      avatar: CircleAvatar(backgroundColor: color),
      label: Text('${object.label} $pct%'),
      backgroundColor: color.withValues(alpha: 0.15),
    );
  }
}
