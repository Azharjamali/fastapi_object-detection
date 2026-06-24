import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../providers/detection_provider.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _urlController;
  late double _confidence;
  late int _frameInterval;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: AppConfig.baseUrl);
    _confidence = AppConfig.confidenceThreshold;
    _frameInterval = AppConfig.frameIntervalMs;
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;

    await AppConfig.saveBaseUrl(url);
    await AppConfig.saveConfidenceThreshold(_confidence);
    await AppConfig.saveFrameIntervalMs(_frameInterval);

    ref.read(apiClientProvider).updateBaseUrl(url);
    ref.read(settingsBaseUrlProvider.notifier).state = url;
    ref.read(settingsConfidenceProvider.notifier).state = _confidence;
    ref.read(settingsFrameIntervalProvider.notifier).state = _frameInterval;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Settings saved')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _urlController,
            decoration: const InputDecoration(
              labelText: 'Server URL',
              hintText: 'http://192.168.1.42:8000',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: 16),
          InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Client ID',
              border: OutlineInputBorder(),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    AppConfig.clientId,
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy),
                  onPressed: () {
                    Clipboard.setData(
                      ClipboardData(text: AppConfig.clientId),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Client ID copied')),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('Default Confidence: ${_confidence.toStringAsFixed(2)}'),
          Slider(
            value: _confidence,
            min: 0.1,
            max: 1.0,
            divisions: 9,
            label: _confidence.toStringAsFixed(2),
            onChanged: (v) => setState(() => _confidence = v),
          ),
          const SizedBox(height: 8),
          Text('Frame Send Interval: ${_frameInterval}ms'),
          Slider(
            value: _frameInterval.toDouble(),
            min: 50,
            max: 500,
            divisions: 9,
            label: '${_frameInterval}ms',
            onChanged: (v) => setState(() => _frameInterval = v.round()),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _save,
            child: const Text('Save Settings'),
          ),
        ],
      ),
    );
  }
}
