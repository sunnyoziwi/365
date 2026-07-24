import 'package:frontend/features/tour/domain/entities/tour.dart';

abstract class TourRepository {
  Future<List<Tour>> getTours();
}
