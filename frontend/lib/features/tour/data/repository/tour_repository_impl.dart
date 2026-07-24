import 'package:frontend/features/tour/domain/repository/tour_repository.dart';
import 'package:frontend/features/tour/domain/entities/tour.dart';
import '../datasources/tour_remote_datasource.dart';

class TourRepositoryImpl implements TourRepository {
  @override
  Future<List<Tour>> getTours() async {
    try {
      final models = await TourService.fetchTours();
      // TourModel kế thừa Tour nên hoàn toàn hợp lệ
      return models;
    } catch (e) {
      throw Exception('Failed to load tours');
    }
  }
}
