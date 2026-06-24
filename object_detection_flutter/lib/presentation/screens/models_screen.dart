import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/failure.dart';
import '../../data/models/model_info.dart';
import '../providers/detection_provider.dart';

class ModelsScreen extends ConsumerStatefulWidget {
  const ModelsScreen({super.key});

  @override
  ConsumerState<ModelsScreen> createState() => _ModelsScreenState();
}

class _ModelsScreenState extends ConsumerState<ModelsScreen> {
  List<ModelInfo> _models = [];
  bool _loading = true;
  String? _error;
  String? _switching;

  @override
  void initState() {
    super.initState();
    _loadModels();
  }

  Future<void> _loadModels() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final models = await ref.read(getAvailableModelsProvider)();
      if (mounted) {
        setState(() {
          _models = models;
          _loading = false;
        });
      }
    } on Failure catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    }
  }

  Future<void> _switchModel(ModelInfo model) async {
    if (model.isActive) return;

    setState(() => _switching = model.name);

    try {
      await ref.read(switchModelProvider)(model.name);
      ref.read(wsServiceProvider).sendConfig(model: model.name);
      ref.read(activeModelProvider.notifier).state = model.name;
      await _loadModels();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Switched to ${model.name}')),
        );
      }
    } on Failure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _switching = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Models')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _loadModels,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadModels,
                  child: ListView.builder(
                    itemCount: _models.length,
                    itemBuilder: (context, index) {
                      final model = _models[index];
                      final isSwitching = _switching == model.name;

                      return ListTile(
                        title: Row(
                          children: [
                            Text(model.displayName),
                            if (model.isActive) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'Active',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          [
                            model.device,
                            if (model.numClasses != null)
                              '${model.numClasses} classes',
                          ].join('  •  '),
                        ),
                        trailing: isSwitching
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : model.isActive
                                ? const Icon(Icons.check, color: Colors.green)
                                : const Icon(Icons.swap_horiz),
                        onTap: () => _switchModel(model),
                      );
                    },
                  ),
                ),
    );
  }
}
