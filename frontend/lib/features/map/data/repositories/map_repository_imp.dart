import 'package:frontend/features/map/domain/repository/map_repositories.dart';
import 'package:frontend/core/domain/entities/map_item.dart';
import '../datasources/map_remote_datasource.dart';

class MapRepositoryImpl implements MapRepository {
  final MapRemoteDataSource remoteDataSource;

  MapRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<MapItem>> getMapItems(String targetId) async {
    try {
      final models = await remoteDataSource.fetchMapItems(targetId);
      // Data layer trả models về, vì models kế thừa MapItem nên hoàn toàn hợp lệ
      return models; 
    } catch (e) {
      throw Exception('Failed to load map data');
    }
  }
}