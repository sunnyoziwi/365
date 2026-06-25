import 'package:frontend/features/place/data/models/place_model.dart';

class MapItem {
  final String id;
  final double lat;
  final double lng;
  final String title;
  final String priceTag;
  final String categoryIcon;
  final PlaceModel rawData;

  MapItem({
    required this.id,
    required this.lat,
    required this.lng,
    required this.title,
    required this.priceTag,
    required this.categoryIcon,
    PlaceModel? rawData,
  }) : rawData = rawData ??
            PlaceModel(
              placeId: id,
              name: title,
              lat: lat,
              lng: lng,
              category: categoryIcon,
              price: priceTag,
            );
}
