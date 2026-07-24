import 'package:frontend/features/trip/domain/repositories/trip_repository.dart';

class GetDestinationPhotoUseCase {
  final TripRepository repository;
  GetDestinationPhotoUseCase(this.repository);

  Future<String?> call(String destination) =>
      repository.getDestinationPhoto(destination);
}
