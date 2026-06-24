import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'presentation/providers/detection_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.load();

  runApp(
    ProviderScope(
      child: const _ConnectivityWrapper(child: ObjectDetectionApp()),
    ),
  );
}

class _ConnectivityWrapper extends ConsumerStatefulWidget {
  const _ConnectivityWrapper({required this.child});

  final Widget child;

  @override
  ConsumerState<_ConnectivityWrapper> createState() =>
      _ConnectivityWrapperState();
}

class _ConnectivityWrapperState extends ConsumerState<_ConnectivityWrapper> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _listenConnectivity());
  }

  void _listenConnectivity() {
    final networkInfo = ref.read(networkInfoProvider);
    networkInfo.onConnectivityChanged.listen((connected) {
      ref.read(isOnlineProvider.notifier).state = connected;
    });
    networkInfo.isConnected.then((connected) {
      ref.read(isOnlineProvider.notifier).state = connected;
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
