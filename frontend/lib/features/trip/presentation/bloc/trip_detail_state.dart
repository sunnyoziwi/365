import 'package:frontend/features/trip/domain/entities/trip.dart';

abstract class TripDetailState {}

class TripDetailInitial extends TripDetailState {}

class TripDetailLoading extends TripDetailState {}

class TripDetailLoaded extends TripDetailState {
  final TripDetail trip;
  TripDetailLoaded({required this.trip});
}

class TripDetailError extends TripDetailState {
  final String message;
  TripDetailError(this.message);
}
