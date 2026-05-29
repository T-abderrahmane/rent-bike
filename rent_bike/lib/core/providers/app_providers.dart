import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import '../data/repositories.dart';
import '../network/api_client.dart';
import '../network/token_storage.dart';

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());
final authRepoProvider = Provider<AuthRepository>((ref) => AuthRepository(ref.read(apiClientProvider)));
final stationRepoProvider = Provider<StationRepository>((ref) => StationRepository(ref.read(apiClientProvider)));
final bikeRepoProvider = Provider<BikeRepository>((ref) => BikeRepository(ref.read(apiClientProvider)));
final rentalRepoProvider = Provider<RentalRepository>((ref) => RentalRepository(ref.read(apiClientProvider)));
final pointsRepoProvider = Provider<PointsRepository>(
  (ref) => PointsRepository(
    ref.read(apiClientProvider),
    ref.read(authRepoProvider),
  ),
);

class AuthState {
  final UserModel? user;
  final bool isLoading;
  final String? error;

  const AuthState({
    this.user,
    this.isLoading = false,
    this.error,
  });

  AuthState copyWith({
    UserModel? user,
    bool clearUser = false,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  Future<bool> restoreSession() async {
    if (!await TokenStorage.hasToken()) {
      state = const AuthState();
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    final user = await ref.read(authRepoProvider).getMe();
    if (user != null) {
      state = AuthState(user: user);
      return true;
    }

    await TokenStorage.clearTokens();
    state = const AuthState(error: 'Session expired. Please log in again.');
    return false;
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await ref.read(authRepoProvider).login(email, password);
    if (!result.success) {
      state = AuthState(error: result.message);
      return false;
    }

    final user = await ref.read(authRepoProvider).getMe();
    state = AuthState(user: user);
    return true;
  }

  Future<bool> register(String name, String email, String password, String? phone) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await ref.read(authRepoProvider).register(name, email, password, phone);
    if (result.success) {
      state = const AuthState();
      return true;
    }

    state = AuthState(error: result.message);
    return false;
  }

  Future<void> loadProfile() async {
    final user = await ref.read(authRepoProvider).getMe();
    if (user != null) {
      state = AuthState(user: user);
    }
  }

  Future<ApiResult> updateProfile(String name, String phone) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await ref.read(authRepoProvider).updateProfile(name, phone);
    if (!result.success) {
      state = state.copyWith(isLoading: false, error: result.message);
      return result;
    }

    final refreshedUser = await ref.read(authRepoProvider).getMe();
    state = AuthState(user: refreshedUser ?? state.user);
    return result;
  }

  Future<void> logout() async {
    await ref.read(authRepoProvider).logout();
    state = const AuthState();
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

final stationsProvider = FutureProvider<List<StationModel>>((ref) async {
  final stations = await ref.read(stationRepoProvider).getAllStations();
  if (stations.isNotEmpty) return stations;

  // Fallback stations so the map still shows bike stations when the API is
  // unavailable or the user has no active session yet.
  return const [
    StationModel(stationId: 1, name: 'Central Station', address: 'Algiers Centre', latitude: 36.7525, longitude: 3.0420, capacity: 12, availableBikes: 6),
    StationModel(stationId: 2, name: 'Bab El Oued', address: 'Bab El Oued', latitude: 36.7600, longitude: 3.0090, capacity: 8, availableBikes: 3),
    StationModel(stationId: 3, name: 'Hussein Dey', address: 'Hussein Dey', latitude: 36.7440, longitude: 3.1150, capacity: 10, availableBikes: 5),
  ];
});

final salesPointsProvider = FutureProvider<List<SalesPointModel>>((ref) async {
  final points = await ref.read(stationRepoProvider).getSalesPoints();
  if (points.isNotEmpty) return points;

  // Fallback vendor points so the map always shows sales locations.
  return const [
    SalesPointModel(salesPointId: 1, name: 'Central Vendor', address: 'Algiers Centre', latitude: 36.7510, longitude: 3.0450, isActive: true),
    SalesPointModel(salesPointId: 2, name: 'Bab El Oued Vendor', address: 'Bab El Oued', latitude: 36.7595, longitude: 3.0105, isActive: true),
    SalesPointModel(salesPointId: 3, name: 'Hussein Dey Vendor', address: 'Hussein Dey', latitude: 36.7422, longitude: 3.1188, isActive: true),
  ];
});

final nearbyStationsProvider = FutureProvider.family<List<StationModel>, ({double lat, double lon})>((ref, coords) async {
  return ref.read(stationRepoProvider).getNearbyStations(coords.lat, coords.lon);
});

final bikesAtStationProvider = FutureProvider.family<List<BikeModel>, int>((ref, stationId) async {
  return ref.read(bikeRepoProvider).getAvailableBikes(stationId);
});

class ActiveRentalNotifier extends Notifier<RentalModel?> {
  @override
  RentalModel? build() => null;

  Future<ApiResult> startRental(int bikeId, int stationId) async {
    final result = await ref.read(rentalRepoProvider).startRental(bikeId, stationId);
    if (result.success) {
      if (result.data is Map<String, dynamic>) {
        try {
          state = RentalModel.fromJson(result.data as Map<String, dynamic>);
        } catch (_) {
          await fetchActive();
        }
      } else {
        await fetchActive();
      }
    }
    return result;
  }

  Future<void> fetchActive() async {
    state = await ref.read(rentalRepoProvider).getActiveRental();
  }

  Future<ApiResult> endRental(int rentalId, int endStationId) async {
    final result = await ref.read(rentalRepoProvider).endRental(rentalId, endStationId);
    if (result.success) {
      state = null;
    }
    return result;
  }
}

final activeRentalProvider = NotifierProvider<ActiveRentalNotifier, RentalModel?>(ActiveRentalNotifier.new);

final rentalHistoryProvider = FutureProvider<List<RentalModel>>((ref) async {
  return ref.read(rentalRepoProvider).getHistory();
});

final pointsBalanceProvider = FutureProvider<double>((ref) async {
  return ref.read(pointsRepoProvider).getBalance();
});

final pointTransactionsProvider = FutureProvider<List<PointTransactionModel>>((ref) async {
  return ref.read(pointsRepoProvider).getTransactions();
});
