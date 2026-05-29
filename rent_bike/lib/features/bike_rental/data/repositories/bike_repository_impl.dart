import '../../domain/entities/bike.dart';
import '../../domain/repositories/bike_repository.dart';

class BikeRepositoryImpl implements BikeRepository {
  @override
  Future<List<Bike>> getNearbyBikes() async {
    await Future.delayed(const Duration(seconds: 1));
    return [
      Bike(id: '1', name: 'Electric City Bike', latitude: 40.7128, longitude: -74.0060, batteryLevel: 85, isAvailable: true),
      Bike(id: '2', name: 'Mountain Cruiser', latitude: 40.7138, longitude: -74.0070, batteryLevel: 40, isAvailable: true),
      Bike(id: '3', name: 'Urban Commuter', latitude: 40.7148, longitude: -74.0050, batteryLevel: 92, isAvailable: false),
    ];
  }

  @override
  Future<Bike> getBikeById(String id) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return Bike(id: id, name: 'Electric City Bike', latitude: 40.7128, longitude: -74.0060, batteryLevel: 85, isAvailable: true);
  }
}
