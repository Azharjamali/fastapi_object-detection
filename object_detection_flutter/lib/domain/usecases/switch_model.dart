import '../repositories/detection_repository.dart';

class SwitchModel {
  SwitchModel(this._repository);

  final DetectionRepository _repository;

  Future<void> call(String modelName) => _repository.switchModel(modelName);
}
