import 'dart:math' as math;

import '../network/api_client.dart';
import '../network/api_constants.dart';
import '../network/token_storage.dart';
import 'models.dart';

class AuthRepository {
  final ApiClient _api;
  AuthRepository(this._api);

  Future<ApiResult> login(String email, String password) async {
    final result = await _api.post(
      ApiConstants.login,
      body: {'email': email, 'password': password},
      auth: false,
    );
    if (result.success && result.data is Map<String, dynamic>) {
      final data = result.data as Map<String, dynamic>;
      final token = data['token'] as String?;
      if (token != null && token.isNotEmpty) {
        await TokenStorage.saveTokens(
          token: token,
          refreshToken: data['refreshToken'] as String? ?? '',
        );
      }
    }
    return result;
  }

  Future<ApiResult> register(
    String name,
    String email,
    String password,
    String? phone,
  ) {
    return _api.post(
      ApiConstants.register,
      body: {
        'name': name,
        'email': email,
        'password': password,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
      },
      auth: false,
    );
  }

  Future<UserModel?> getMe() async {
    for (final endpoint in [ApiConstants.me, ApiConstants.legacyMe]) {
      final result = await _api.get(endpoint);
      if (result.success && result.data is Map<String, dynamic>) {
        return UserModel.fromJson(result.data as Map<String, dynamic>);
      }
    }
    return null;
  }

  Future<ApiResult> updateProfile(String name, String phone) {
    return _api.put(
      ApiConstants.userProfile,
      body: {'name': name, 'phone': phone},
    );
  }

  Future<bool> isVerified() async {
    final result = await _api.get(ApiConstants.verificationStatus);
    if (result.success && result.data is Map<String, dynamic>) {
      final data = result.data as Map<String, dynamic>;
      return data['isVerified'] as bool? ?? false;
    }
    final user = await getMe();
    return user?.isVerified ?? false;
  }

  Future<ApiResult> uploadVerification(String documentDataUrl) {
    return _api.post(
      ApiConstants.userVerificationUpload,
      body: {'documentBase64': documentDataUrl},
    );
  }

  Future<void> logout() async {
    final result = await _api.post(ApiConstants.logout);
    if (!result.isNotFound) {
      await TokenStorage.clearTokens();
      return;
    }
    await TokenStorage.clearTokens();
  }
}

class StationRepository {
  final ApiClient _api;
  StationRepository(this._api);

  Future<List<StationModel>> getAllStations() async {
    for (final endpoint in [ApiConstants.stations, ApiConstants.legacyStations]) {
      final result = await _api.get(endpoint);
      final stations = _parseStationList(result);
      if (stations.isNotEmpty || result.success) return stations;
    }
    return [];
  }

  Future<List<StationModel>> getNearbyStations(
    double lat,
    double lon, {
    double radius = 5,
  }) async {
    final result = await _api.get(
      ApiConstants.nearbyStations,
      queryParams: {
        'lat': '$lat',
        'lon': '$lon',
        'radius': '$radius',
      },
    );
    final apiStations = _parseStationList(result);
    if (apiStations.isNotEmpty) return apiStations;

    final stations = await getAllStations();
    final nearby = stations
        .where((station) => _distanceKm(lat, lon, station.latitude, station.longitude) <= radius)
        .toList()
      ..sort(
        (a, b) => _distanceKm(lat, lon, a.latitude, a.longitude)
            .compareTo(_distanceKm(lat, lon, b.latitude, b.longitude)),
      );
    return nearby;
  }

  Future<List<SalesPointModel>> getSalesPoints() async {
    final result = await _api.get(ApiConstants.salesPoints);
    if (!result.success || result.data is! List) return [];
    return (result.data as List)
        .whereType<Map<String, dynamic>>()
        .map(SalesPointModel.fromJson)
        .toList();
  }

  List<StationModel> _parseStationList(ApiResult result) {
    if (!result.success || result.data is! List) return [];
    return (result.data as List)
        .whereType<Map<String, dynamic>>()
        .map(StationModel.fromJson)
        .toList();
  }
}

class BikeRepository {
  final ApiClient _api;
  BikeRepository(this._api);

  Future<List<BikeModel>> getAvailableBikes(int stationId) async {
    final result = await _api.get(
      ApiConstants.availableBikes,
      queryParams: {'stationId': '$stationId'},
    );
    if (!result.success || result.data is! List) return [];
    return (result.data as List)
        .whereType<Map<String, dynamic>>()
        .map(BikeModel.fromJson)
        .toList();
  }
}

class RentalRepository {
  final ApiClient _api;
  RentalRepository(this._api);

  Future<ApiResult> startRental(int bikeId, int startStationId) {
    return _api.post(
      ApiConstants.startRental,
      body: {'bikeId': bikeId, 'startStationId': startStationId},
    );
  }

  Future<RentalModel?> getActiveRental() async {
    final result = await _api.get(ApiConstants.activeRental);
    if (result.success && result.data is Map<String, dynamic>) {
      return RentalModel.fromJson(result.data as Map<String, dynamic>);
    }

    final history = await getHistory();
    for (final rental in history) {
      if (rental.isOngoing) return rental;
    }
    return null;
  }

  Future<ApiResult> endRental(
    int rentalId,
    int endStationId, {
    double? lat,
    double? lon,
  }) {
    return _api.post(
      ApiConstants.endRental(rentalId),
      body: {
        'endStationId': endStationId,
        if (lat != null) 'latitude': lat,
        if (lon != null) 'longitude': lon,
      },
    );
  }

  Future<List<RentalModel>> getHistory() async {
    final result = await _api.get(ApiConstants.rentalHistory);
    if (!result.success || result.data is! List) return [];

    final history = (result.data as List)
        .whereType<Map<String, dynamic>>()
        .map(RentalModel.fromJson)
        .toList();
    history.sort((a, b) {
      final aTime = a.startTime?.millisecondsSinceEpoch ?? 0;
      final bTime = b.startTime?.millisecondsSinceEpoch ?? 0;
      return bTime.compareTo(aTime);
    });
    return history;
  }
}

class PointsRepository {
  final ApiClient _api;
  final AuthRepository _authRepository;

  PointsRepository(this._api, this._authRepository);

  Future<double> getBalance() async {
    final result = await _api.get(ApiConstants.pointsBalance);
    if (result.success && result.data != null) {
      if (result.data is num) return (result.data as num).toDouble();
      if (result.data is Map<String, dynamic>) {
        final data = result.data as Map<String, dynamic>;
        final balance = data['balance'] ?? data['pointBalance'] ?? data['pointsBalance'];
        if (balance is num) return balance.toDouble();
      }
    }
    final user = await _authRepository.getMe();
    return user?.pointBalance ?? 0;
  }

  Future<ApiResult> purchasePoints(double amount, String paymentMethod) async {
    final primary = await _api.post(
      ApiConstants.purchasePoints,
      body: {'amount': amount, 'paymentMethod': paymentMethod},
    );
    if (primary.success || primary.statusCode != 400) return primary;

    return _api.post(
      ApiConstants.purchasePoints,
      body: {'amountPaid': amount, 'paymentMethod': paymentMethod},
    );
  }

  Future<List<PointTransactionModel>> getTransactions() async {
    final result = await _api.get(ApiConstants.pointTransactions);
    if (!result.success || result.data is! List) return [];
    return (result.data as List)
        .whereType<Map<String, dynamic>>()
        .map(PointTransactionModel.fromJson)
        .toList();
  }
}

double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
  const earthRadius = 6371.0;
  final dLat = _degreesToRadians(lat2 - lat1);
  final dLon = _degreesToRadians(lon2 - lon1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_degreesToRadians(lat1)) *
          math.cos(_degreesToRadians(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return earthRadius * c;
}

double _degreesToRadians(double degrees) => degrees * (math.pi / 180);
