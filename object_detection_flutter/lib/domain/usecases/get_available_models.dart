import '../repositories/detection_repository.dart';
import '../../data/models/model_info.dart';

class GetAvailableModels {
  GetAvailableModels(this._repository);

  final DetectionRepository _repository;

  Future<List<ModelInfo>> call() => _repository.getModels();
}
