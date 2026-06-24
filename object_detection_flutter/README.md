# Object Detection Flutter

Production-ready Flutter app for real-time camera-based object detection via WebSocket, connected to a FastAPI backend.

## Prerequisites

- Flutter SDK 3.11+
- Running FastAPI Object Detection API (see backend repo)
- iOS Simulator, Android Emulator, or physical device

## Quick Start

1. **Find your Mac LAN IP** (for physical device testing):

   ```bash
   ipconfig getifaddr en0
   ```

2. **Configure the server URL** in `lib/core/config/app_config.dart` or in-app Settings:

   ```dart
   static const String defaultBaseUrl = 'http://YOUR_IP:8000';
   ```

   | Environment       | Base URL                    |
   |-------------------|-----------------------------|
   | iOS Simulator     | `http://127.0.0.1:8000`     |
   | Android Emulator  | `http://10.0.2.2:8000`      |
   | Physical device   | `http://<LAN_IP>:8000`      |

3. **Install dependencies and generate JSON code**:

   ```bash
   cd object_detection_flutter
   flutter pub get
   dart run build_runner build --delete-conflicting-outputs
   ```

4. **Run the app**:

   ```bash
   flutter run
   ```

## Project Structure

Clean Architecture + MVVM with Riverpod:

- `lib/core/` — Config, networking, utilities, errors
- `lib/data/` — Models, datasources, repository implementations
- `lib/domain/` — Repository contracts, use cases
- `lib/presentation/` — Screens, widgets, Riverpod providers

## Features

- **Live Detection** — Camera preview with WebSocket frame streaming and bounding box overlay
- **Gallery Detection** — Upload images via REST `POST /api/v1/detect/image`
- **History** — Paginated detection logs
- **Models** — List and switch YOLO models
- **Settings** — Server URL, client ID, confidence threshold, frame interval

## API Endpoints

| Method | Path                        | Description              |
|--------|-----------------------------|--------------------------|
| GET    | `/api/v1/health`            | Server health check      |
| POST   | `/api/v1/detect/image`      | Image file detection     |
| POST   | `/api/v1/detect/base64`     | Base64 image detection   |
| GET    | `/api/v1/detect/history`    | Paginated history        |
| GET    | `/api/v1/models`            | Available models         |
| POST   | `/api/v1/models/switch`     | Switch active model      |
| GET    | `/api/v1/metrics`           | Server metrics           |

WebSocket: `ws://<host>/ws/detect/<client_id>`

## Testing

```bash
flutter test
```

## Platform Notes

- Android uses cleartext HTTP in debug (see `AndroidManifest.xml`)
- iOS allows arbitrary loads for dev (see `Info.plist`)
- Camera permission is requested at runtime
