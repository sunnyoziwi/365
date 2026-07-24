import 'package:frontend/core/data/models/place_model.dart';
import 'package:frontend/features/trip/domain/repositories/trip_repository.dart';

class GetPlaceAutocompleteUseCase {
  final TripRepository repository;
  GetPlaceAutocompleteUseCase(this.repository);

  Future<List<PlaceSuggestion>> call(String query) =>
      repository.getPlaceAutocomplete(query);
}
