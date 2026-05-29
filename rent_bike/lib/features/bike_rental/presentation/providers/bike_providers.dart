import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/bike_repository_impl.dart';
import '../../domain/entities/bike.dart';
import '../../domain/repositories/bike_repository.dart';

final bikeRepositoryProvider = Provider<BikeRepository>((ref) {
  return BikeRepositoryImpl();
});

final availableBikesProvider = FutureProvider<List<Bike>>((ref) async {
  final repository = ref.watch(bikeRepositoryProvider);
  return repository.getNearbyBikes();
});
