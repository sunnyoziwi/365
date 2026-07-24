import 'package:frontend/features/trip/domain/entities/trip.dart';
import 'package:frontend/features/trip/domain/repositories/trip_repository.dart';

class GetTripsUseCase {
  final TripRepository repository;
  GetTripsUseCase(this.repository);

  Future<List<Trip>> call() => repository.getTrips();
}
