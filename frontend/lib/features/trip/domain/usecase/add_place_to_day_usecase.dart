import 'package:frontend/core/data/models/place_model.dart';
import 'package:frontend/features/trip/domain/repositories/trip_repository.dart';

class AddPlaceToDayUseCase {
  final TripRepository repository;
  AddPlaceToDayUseCase(this.repository);

  Future<void> call(String tripId, int day, PlaceModel place) =>
      repository.addPlaceToDay(tripId, day, place);
}
