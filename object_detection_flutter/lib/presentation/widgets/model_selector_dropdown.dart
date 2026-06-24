import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../providers/detection_provider.dart';

class ModelSelectorDropdown extends ConsumerWidget {
  const ModelSelectorDropdown({
    super.key,
    required this.models,
    required this.onModelSelected,
  });

  final List<String> models;
  final ValueChanged<String> onModelSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeModel = ref.watch(activeModelProvider);

    return DropdownButtonFormField<String>(
      initialValue: models.contains(activeModel) ? activeModel : models.firstOrNull,
      decoration: const InputDecoration(
        labelText: 'Model',
        border: OutlineInputBorder(),
      ),
      items: models
          .map((m) => DropdownMenuItem(value: m, child: Text(m)))
          .toList(),
      onChanged: (value) {
        if (value != null) onModelSelected(value);
      },
    );
  }
}

class DetectionSettingsSheet extends ConsumerStatefulWidget {
  const DetectionSettingsSheet({
    super.key,
    required this.models,
    required this.onApply,
  });

  final List<String> models;
  final void Function({required double confidence, String? model}) onApply;

  @override
  ConsumerState<DetectionSettingsSheet> createState() =>
      _DetectionSettingsSheetState();
}

class _DetectionSettingsSheetState
    extends ConsumerState<DetectionSettingsSheet> {
  late double _confidence;
  String? _selectedModel;

  @override
  void initState() {
    super.initState();
    _confidence = AppConfig.confidenceThreshold;
    _selectedModel = ref.read(activeModelProvider);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Detection Settings',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          Text('Confidence: ${_confidence.toStringAsFixed(2)}'),
          Slider(
            value: _confidence,
            min: 0.1,
            max: 1.0,
            divisions: 9,
            label: _confidence.toStringAsFixed(2),
            onChanged: (v) => setState(() => _confidence = v),
          ),
          if (widget.models.isNotEmpty) ...[
            const SizedBox(height: 8),
            ModelSelectorDropdown(
              models: widget.models,
              onModelSelected: (m) => setState(() => _selectedModel = m),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              widget.onApply(
                confidence: _confidence,
                model: _selectedModel,
              );
              Navigator.pop(context);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }
}
