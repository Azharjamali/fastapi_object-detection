import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class AppConfig {
  static const String defaultBaseUrl = 'http://127.0.0.1:8000';
  static const String _baseUrlKey = 'base_url';
  static const String _clientIdKey = 'client_id';
  static const String _confidenceKey = 'confidence_threshold';
  static const String _frameIntervalKey = 'frame_interval_ms';

  static String baseUrl = defaultBaseUrl;
  static String clientId = '';
  static String activeModel = 'yolov8n';
  static double confidenceThreshold = 0.5;
  static double iouThreshold = 0.45;
  static int frameIntervalMs = 150;

  static String get wsBaseUrl => baseUrl.replaceFirst('http', 'ws');

  static String detectionWsEndpoint(String id) => '$wsBaseUrl/ws/detect/$id';

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    baseUrl = prefs.getString(_baseUrlKey) ?? defaultBaseUrl;
    clientId = prefs.getString(_clientIdKey) ?? '';
    if (clientId.isEmpty) {
      clientId = const Uuid().v4();
      await prefs.setString(_clientIdKey, clientId);
    }
    confidenceThreshold = prefs.getDouble(_confidenceKey) ?? 0.5;
    frameIntervalMs = prefs.getInt(_frameIntervalKey) ?? 150;
  }

  static Future<void> saveBaseUrl(String url) async {
    baseUrl = url;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, url);
  }

  static Future<void> saveConfidenceThreshold(double value) async {
    confidenceThreshold = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_confidenceKey, value);
  }

  static Future<void> saveFrameIntervalMs(int value) async {
    frameIntervalMs = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_frameIntervalKey, value);
  }
}
