import 'package:frontend/features/trip/domain/entities/trip.dart';
import 'package:frontend/features/trip/domain/repositories/trip_repository.dart';

class GetTripDetailUseCase {
  final TripRepository repository;
  GetTripDetailUseCase(this.repository);

  Future<TripDetail?> call(String tripId) => repository.getTripDetail(tripId);
}
