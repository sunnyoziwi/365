import 'package:frontend/features/tour/domain/repository/tour_repository.dart';
import 'package:frontend/features/tour/domain/entities/tour.dart';

class GetToursUseCase {
  final TourRepository repository;

  GetToursUseCase(this.repository);

  Future<List<Tour>> call() {
    return repository.getTours();
  }
}
