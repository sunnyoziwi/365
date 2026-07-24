import 'package:frontend/features/trip/domain/repositories/trip_repository.dart';

class RenameTripUseCase {
  final TripRepository repository;
  RenameTripUseCase(this.repository);

  Future<void> call(String tripId, String title) =>
      repository.renameTrip(tripId, title);
}
