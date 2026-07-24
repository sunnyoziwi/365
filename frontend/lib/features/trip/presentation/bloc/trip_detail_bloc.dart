import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:frontend/features/trip/domain/usecase/get_trip_detail_usecase.dart';
import 'package:frontend/features/trip/domain/usecase/add_place_to_day_usecase.dart';
import 'trip_detail_event.dart';
import 'trip_detail_state.dart';

class TripDetailBloc extends Bloc<TripDetailEvent, TripDetailState> {
  final GetTripDetailUseCase getTripDetailUseCase;
  final AddPlaceToDayUseCase addPlaceToDayUseCase;

  String? _currentTripId;

  TripDetailBloc({
    required this.getTripDetailUseCase,
    required this.addPlaceToDayUseCase,
  }) : super(TripDetailInitial()) {
    on<LoadTripDetailEvent>((event, emit) async {
      _currentTripId = event.tripId;
      emit(TripDetailLoading());
      try {
        final trip = await getTripDetailUseCase.call(event.tripId);
        if (trip != null) {
          emit(TripDetailLoaded(trip: trip));
        } else {
          emit(TripDetailError('Trip not found'));
        }
      } catch (e) {
        emit(TripDetailError(e.toString()));
      }
    });

    on<AddPlaceToDayEvent>((event, emit) async {
      final tripId = _currentTripId;
      if (tripId == null) return;
      await addPlaceToDayUseCase.call(tripId, event.day, event.place);
      add(LoadTripDetailEvent(tripId));
    });
  }
}
