import 'package:frontend/core/data/models/place_model.dart';

abstract class TripDetailEvent {}

class LoadTripDetailEvent extends TripDetailEvent {
  final String tripId;
  LoadTripDetailEvent(this.tripId);
}

class AddPlaceToDayEvent extends TripDetailEvent {
  final int day;
  final PlaceModel place;
  AddPlaceToDayEvent(this.day, this.place);
}
