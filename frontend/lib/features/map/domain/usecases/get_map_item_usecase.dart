import 'package:frontend/features/map/domain/repositories/map_repositories.dart';
import '../entities/map_item.dart';

class GetMapItemsUseCase {
  final MapRepository repository;

  GetMapItemsUseCase(this.repository);

  Future<List<MapItem>> call(String locationOrTourId) {
    return repository.getMapItems(locationOrTourId);
  }
}