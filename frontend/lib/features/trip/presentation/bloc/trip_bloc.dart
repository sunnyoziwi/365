import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:frontend/features/trip/domain/usecase/get_trips_usecase.dart';
import 'package:frontend/features/trip/domain/usecase/create_trip_usecase.dart';
import 'package:frontend/features/trip/domain/usecase/delete_trip_usecase.dart';
import 'package:frontend/features/trip/domain/usecase/rename_trip_usecase.dart';
import 'trip_event.dart';
import 'trip_state.dart';

class TripBloc extends Bloc<TripEvent, TripState> {
  final GetTripsUseCase getTripsUseCase;
  final CreateTripUseCase createTripUseCase;
  final DeleteTripUseCase deleteTripUseCase;
  final RenameTripUseCase renameTripUseCase;

  TripBloc({
    required this.getTripsUseCase,
    required this.createTripUseCase,
    required this.deleteTripUseCase,
    required this.renameTripUseCase,
  }) : super(TripInitial()) {
    on<LoadTripsEvent>((event, emit) async {
      emit(TripLoading());
      try {
        final trips = await getTripsUseCase.call();
        emit(TripLoaded(trips: trips));
      } catch (e) {
        emit(TripError(e.toString()));
      }
    });

    on<CreateTripEvent>((event, emit) async {
      await createTripUseCase.call(event.data);
      add(LoadTripsEvent());
    });

    on<DeleteTripEvent>((event, emit) async {
      await deleteTripUseCase.call(event.tripId);
      add(LoadTripsEvent());
    });

    on<RenameTripEvent>((event, emit) async {
      await renameTripUseCase.call(event.tripId, event.title);
      add(LoadTripsEvent());
    });
  }
}
