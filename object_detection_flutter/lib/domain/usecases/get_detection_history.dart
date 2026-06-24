import '../repositories/detection_repository.dart';
import '../../data/models/detection_history.dart';

class GetDetectionHistory {
  GetDetectionHistory(this._repository);

  final DetectionRepository _repository;

  Future<PaginatedHistory> call({int page = 1, int pageSize = 20}) =>
      _repository.getHistory(page: page, pageSize: pageSize);
}
