import '../entities/bike.dart';

abstract class BikeRepository {
  Future<List<Bike>> getNearbyBikes();
  Future<Bike> getBikeById(String id);
}
