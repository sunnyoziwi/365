import 'package:frontend/core/domain/entities/map_item.dart';

abstract class MapState {}

class MapInitial extends MapState {}

class MapLoading extends MapState {}

class MapLoaded extends MapState {
  final List<MapItem> items;
  final String? highlightedItemId;

  MapLoaded({required this.items, this.highlightedItemId});
}

class MapError extends MapState {
  final String message;
  MapError(this.message);
}