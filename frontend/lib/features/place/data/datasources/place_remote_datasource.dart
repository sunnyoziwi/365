import 'package:frontend/core/contants/api_urls.dart';
import 'package:frontend/core/network/dio_client.dart';
import 'package:frontend/features/place/data/models/place_model.dart';

class PlaceRemoteDatasource {
  final ApiClient _client;
  PlaceRemoteDatasource(this._client);

  Future<List<PlaceModel>> searchPlaces(String query) async {
    final data = await _client.post(kPlacesSearch, body: {'query': query}) as List;
    return data.map((j) => PlaceModel.fromJson(j)).toList();
  }

  Future<String> getPlacePhoto(String placeId) async {
    final data = await _client.get(kPlacePhoto(placeId)) as Map<String, dynamic>;
    return data['photo_url'] as String? ?? '';
  }

  Future<String> getDestinationPhoto(String destination) async {
    final data = await _client.get(kDestinationPhoto(destination)) as Map<String, dynamic>;
    return data['photo_url'] as String? ?? '';
  }

  Future<List<PlaceSuggestion>> autocomplete(String q) async {
    final data = await _client.get(
      '$kPlacesAutocomplete?q=${Uri.encodeComponent(q)}',
    ) as List;
    return data.map((j) => PlaceSuggestion.fromJson(j)).toList();
  }
}