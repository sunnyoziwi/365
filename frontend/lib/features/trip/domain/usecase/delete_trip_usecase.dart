import 'package:frontend/features/trip/domain/repositories/trip_repository.dart';

class DeleteTripUseCase {
  final TripRepository repository;
  DeleteTripUseCase(this.repository);

  Future<void> call(String tripId) => repository.deleteTrip(tripId);
}
