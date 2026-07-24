import 'package:frontend/features/trip/domain/repositories/trip_repository.dart';

class UploadTripImageUseCase {
  final TripRepository repository;
  UploadTripImageUseCase(this.repository);

  Future<String?> call(String tripId) => repository.uploadTripImage(tripId);
}
