import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class ApiConstants {
  static String get baseUrl {
    const overrideUrl = String.fromEnvironment('GO_BIKE_API_URL');
    if (overrideUrl.isNotEmpty) return overrideUrl;
    if (kIsWeb) return 'http://localhost:8080/api/v1';
    if (Platform.isAndroid) return 'http://10.0.2.2:8080/api/v1';
    return 'http://localhost:8080/api/v1';
  }

  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String refreshToken = '/auth/refresh-token';
  static const String logout = '/auth/logout';

  static const String me = '/users/profile';
  static const String legacyMe = '/auth/me';

  static const String userProfile = '/users/profile';
  static const String verificationStatus = '/users/verification-status';
  static const String userVerificationUpload = '/users/verification/upload';

  static const String stations = '/stations/list';
  static const String legacyStations = '/stations';
  static const String nearbyStations = '/stations/nearby';
  static const String salesPoints = '/sales-points/list';

  static const String availableBikes = '/bikes/available';
  static String bikeStatus(int id) => '/bikes/$id/status';

  static const String startRental = '/rentals/start';
  static const String activeRental = '/rentals/active';
  static String endRental(int id) => '/rentals/end/$id';
  static const String rentalHistory = '/rentals/history';

  static const String pointsBalance = '/points/balance';
  static const String purchasePoints = '/points/purchase';
  static const String pointTransactions = '/points/transactions';
}
