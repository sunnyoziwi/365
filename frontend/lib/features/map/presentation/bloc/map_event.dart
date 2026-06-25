abstract class MapEvent {}

class LoadMapItemsEvent extends MapEvent {
  final String targetId;
  LoadMapItemsEvent(this.targetId);
}

class HighlightMapItemEvent extends MapEvent {
  final String itemId;
  HighlightMapItemEvent(this.itemId);
}