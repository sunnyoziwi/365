import 'package:frontend/features/trip/domain/repositories/trip_repository.dart';

class UpdateTripUseCase {
  final TripRepository repository;
  UpdateTripUseCase(this.repository);

  Future<void> call(String tripId, Map<String, dynamic> data) =>
      repository.updateTrip(tripId, data);
}
