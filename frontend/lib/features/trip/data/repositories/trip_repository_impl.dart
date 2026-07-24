import 'package:frontend/core/data/models/place_model.dart';
import 'package:frontend/features/trip/domain/entities/trip.dart';
import 'package:frontend/features/trip/domain/repositories/trip_repository.dart';
import '../datasources/trip_remote_datasource.dart';

class TripRepositoryImpl implements TripRepository {
  @override
  Future<List<Trip>> getTrips() => TripService.fetchTrips();

  @override
  Future<Trip?> createTrip(Map<String, dynamic> data) =>
      TripService.createTrip(data);

  @override
  Future<TripDetail?> getTripDetail(String tripId) =>
      TripService.fetchTripDetail(tripId);

  @override
  Future<void> updateTrip(String tripId, Map<String, dynamic> data) =>
      TripService.updateTrip(tripId, data);

  @override
  Future<void> deleteTrip(String tripId) => TripService.deleteTrip(tripId);

  @override
  Future<void> renameTrip(String tripId, String title) =>
      TripService.renameTrip(tripId, title);

  @override
  Future<List<PlaceSuggestion>> getPlaceAutocomplete(String query) =>
      TripService.fetchAutocomplete(query);

  @override
  Future<String?> uploadTripImage(String tripId) =>
      TripService.pickAndUploadImage(tripId);

  @override
  Future<void> addPlaceToDay(String tripId, int day, PlaceModel place) =>
      TripService.addPlaceToDay(tripId, day, place);

  @override
  Future<String?> getPlacePhoto(String placeId) =>
      TripService.fetchPlacePhoto(placeId);

  @override
  Future<String?> getDestinationPhoto(String destination) =>
      TripService.fetchDestinationPhoto(destination);
}
