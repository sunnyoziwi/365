import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:frontend/features/map/domain/usecases/get_map_item_usecase.dart';
import 'map_event.dart';
import 'map_state.dart';

class MapBloc extends Bloc<MapEvent, MapState> {
  final GetMapItemsUseCase getMapItemsUseCase;

  MapBloc({required this.getMapItemsUseCase}) : super(MapInitial()) {
    
    on<LoadMapItemsEvent>((event, emit) async {
      emit(MapLoading());
      try {
        final items = await getMapItemsUseCase.call(event.targetId);
        emit(MapLoaded(items: items));
      } catch (e) {
        emit(MapError(e.toString()));
      }
    });

    on<HighlightMapItemEvent>((event, emit) {
      if (state is MapLoaded) {
        final currentState = state as MapLoaded;
        emit(MapLoaded(items: currentState.items, highlightedItemId: event.itemId));
      }
    });
  }
}