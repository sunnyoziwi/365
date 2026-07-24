import 'package:frontend/core/domain/entities/map_item.dart';
// Import file Failure từ core của bạn
// import 'package:frontend/core/error/failures.dart'; 
// import 'package:dartz/dartz.dart';

abstract class MapRepository {
  // Hợp đồng yêu cầu Data layer phải trả về List<MapItem> hoặc lỗi
  Future<List<MapItem>> getMapItems(String locationOrTourId);
  
  // Dùng dartz Either chuẩn Clean Arch (Bỏ comment nếu app bạn dùng dartz)
  // Future<Either<Failure, List<MapItem>>> getMapItems(String id);
}