import 'package:frontend/features/map/domain/repository/map_repositories.dart';
import 'package:frontend/core/domain/entities/map_item.dart';

class GetMapItemsUseCase {
  final MapRepository repository;

  GetMapItemsUseCase(this.repository);

  Future<List<MapItem>> call(String locationOrTourId) {
    return repository.getMapItems(locationOrTourId);
  }
}