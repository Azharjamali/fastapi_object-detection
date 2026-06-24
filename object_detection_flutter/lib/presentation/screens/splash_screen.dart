import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/errors/failure.dart';
import '../providers/detection_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkHealth();
  }

  Future<void> _checkHealth() async {
    setState(() => _error = null);

    try {
      final repo = ref.read(detectionRepositoryProvider);
      ref.read(apiClientProvider).updateBaseUrl(AppConfig.baseUrl);
      final health = await repo.getHealth();

      if (!mounted) return;

      if (health.status == 'healthy') {
        ref.read(activeModelProvider.notifier).state = health.modelName;
        context.go('/home');
      } else {
        setState(() => _error = 'Server status: ${health.status}');
      }
    } on ServerFailure catch (e) {
      if (!mounted) return;
      if (e.statusCode == 503) {
        setState(() => _error = 'Server starting up, retry in 10s');
        Future<void>.delayed(const Duration(seconds: 10), _checkHealth);
      } else {
        setState(() => _error = e.message);
      }
    } on NetworkFailure catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: _error == null
            ? const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Connecting to server...'),
                ],
              )
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: Colors.red),
                    const SizedBox(height: 16),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _checkHealth,
                      child: const Text('Retry'),
                    ),
                    TextButton(
                      onPressed: () => context.go('/settings'),
                      child: const Text('Configure Server URL'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
