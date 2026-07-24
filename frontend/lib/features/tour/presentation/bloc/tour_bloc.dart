import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:frontend/features/tour/domain/usecases/get_tours_usecase.dart';
import 'tour_event.dart';
import 'tour_state.dart';

class TourBloc extends Bloc<TourEvent, TourState> {
  final GetToursUseCase getToursUseCase;

  TourBloc({required this.getToursUseCase}) : super(TourInitial()) {
    on<LoadToursEvent>((event, emit) async {
      emit(TourLoading());
      try {
        final tours = await getToursUseCase.call();
        emit(TourLoaded(tours: tours));
      } catch (e) {
        emit(TourError(e.toString()));
      }
    });
  }
}
