import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';

final settingsBaseUrlProvider =
    StateProvider<String>((_) => AppConfig.baseUrl);

final settingsConfidenceProvider =
    StateProvider<double>((_) => AppConfig.confidenceThreshold);

final settingsFrameIntervalProvider =
    StateProvider<int>((_) => AppConfig.frameIntervalMs);

final settingsClientIdProvider =
    StateProvider<String>((_) => AppConfig.clientId);
