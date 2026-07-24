import 'package:frontend/features/trip/domain/entities/trip.dart';
import 'package:frontend/features/trip/domain/repositories/trip_repository.dart';

class CreateTripUseCase {
  final TripRepository repository;
  CreateTripUseCase(this.repository);

  Future<Trip?> call(Map<String, dynamic> data) => repository.createTrip(data);
}
