import 'dart:io';

import '../../core/config/app_config.dart';
import '../repositories/detection_repository.dart';
import '../../data/models/detection_result.dart';

class DetectImageFile {
  DetectImageFile(this._repository);

  final DetectionRepository _repository;

  Future<DetectionResult> call(File image, {double? confidence}) =>
      _repository.detectImage(
        image,
        confidence: confidence ?? AppConfig.confidenceThreshold,
        clientId: AppConfig.clientId,
      );
}
