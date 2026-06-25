import 'package:frontend/features/map/domain/entities/map_item.dart';
import 'package:frontend/features/place/data/models/place_model.dart';

class MapItemModel extends MapItem {
  MapItemModel({
    required super.id,
    required super.lat,
    required super.lng,
    required super.title,
    required super.priceTag,
    required super.categoryIcon,
    super.rawData,
  });

  factory MapItemModel.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? json['place_id']?.toString() ?? '';
    final title = json['title']?.toString() ?? json['name']?.toString() ?? '';
    final lat = (json['lat'] as num?)?.toDouble() ?? 0.0;
    final lng = (json['lng'] as num?)?.toDouble() ?? 0.0;
    final priceTag =
        json['priceTag']?.toString() ?? json['price']?.toString() ?? '\$';
    final categoryIcon =
        json['categoryIcon']?.toString() ?? json['category']?.toString() ?? '📍';

    return MapItemModel(
      id: id,
      lat: lat,
      lng: lng,
      title: title,
      priceTag: priceTag,
      categoryIcon: categoryIcon,
      rawData: PlaceModel.fromJson({
        ...json,
        'place_id': id,
        'name': title,
        'lat': lat,
        'lng': lng,
        'price': priceTag,
        'category': categoryIcon,
      }),
    );
  }
}
