import 'package:frontend/core/data/models/place_model.dart';
import 'package:frontend/features/trip/domain/entities/trip.dart';

abstract class TripRepository {
  Future<List<Trip>> getTrips();
  Future<Trip?> createTrip(Map<String, dynamic> data);
  Future<TripDetail?> getTripDetail(String tripId);
  Future<void> updateTrip(String tripId, Map<String, dynamic> data);
  Future<void> deleteTrip(String tripId);
  Future<void> renameTrip(String tripId, String title);
  Future<List<PlaceSuggestion>> getPlaceAutocomplete(String query);
  Future<String?> uploadTripImage(String tripId);
  Future<void> addPlaceToDay(String tripId, int day, PlaceModel place);
  Future<String?> getPlacePhoto(String placeId);
  Future<String?> getDestinationPhoto(String destination);
}
