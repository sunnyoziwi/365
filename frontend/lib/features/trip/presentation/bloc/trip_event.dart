abstract class TripEvent {}

class LoadTripsEvent extends TripEvent {}

class CreateTripEvent extends TripEvent {
  final Map<String, dynamic> data;
  CreateTripEvent(this.data);
}

class DeleteTripEvent extends TripEvent {
  final String tripId;
  DeleteTripEvent(this.tripId);
}

class RenameTripEvent extends TripEvent {
  final String tripId;
  final String title;
  RenameTripEvent(this.tripId, this.title);
}
