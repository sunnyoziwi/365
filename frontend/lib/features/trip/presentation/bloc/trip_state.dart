import 'package:frontend/features/trip/domain/entities/trip.dart';

abstract class TripState {}

class TripInitial extends TripState {}

class TripLoading extends TripState {}

class TripLoaded extends TripState {
  final List<Trip> trips;
  TripLoaded({required this.trips});
}

class TripError extends TripState {
  final String message;
  TripError(this.message);
}
