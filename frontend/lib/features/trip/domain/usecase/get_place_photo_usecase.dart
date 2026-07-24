import 'package:frontend/features/trip/domain/repositories/trip_repository.dart';

class GetPlacePhotoUseCase {
  final TripRepository repository;
  GetPlacePhotoUseCase(this.repository);

  Future<String?> call(String placeId) => repository.getPlacePhoto(placeId);
}
