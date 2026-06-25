import 'package:frontend/features/map/data/models/map_item_models.dart';
// import 'package:dio/dio.dart'; // Giả sử bạn dùng Dio từ core

abstract class MapRemoteDataSource {
  Future<List<MapItemModel>> fetchMapItems(String targetId);
}

class MapRemoteDataSourceImpl implements MapRemoteDataSource {
  // final DioClient dioClient;
  // MapRemoteDataSourceImpl(this.dioClient);

  @override
  Future<List<MapItemModel>> fetchMapItems(String targetId) async {
    // Gọi API thực tế ở đây
    // final response = await dioClient.get('/api/v1/map/items/$targetId');
    // return (response.data as List).map((i) => MapItemModel.fromJson(i)).toList();
    
    // Fake data tạm thời để test UI
    await Future.delayed(const Duration(seconds: 1));
    return [
      MapItemModel(id: '1', lat: 21.0313, lng: 105.8516, title: 'Cafe Giảng', priceTag: '\$', categoryIcon: '☕'),
      MapItemModel(id: '2', lat: 21.0285, lng: 105.8542, title: 'Bún chả Hương Liên', priceTag: '\$\$', categoryIcon: '🍽'),
    ];
  }
}
