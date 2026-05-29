class UserModel {
  final int userId;
  final String name;
  final String email;
  final String? phone;
  final double pointBalance;
  final bool isVerified;
  final String? verificationStatus;
  final String? verificationReason;
  final DateTime? registrationDate;
  final bool isActive;
  final String userType;

  const UserModel({
    required this.userId,
    required this.name,
    required this.email,
    this.phone,
    required this.pointBalance,
    required this.isVerified,
    this.verificationStatus,
    this.verificationReason,
    this.registrationDate,
    this.isActive = true,
    this.userType = 'user',
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        userId: _asInt(json['userId']) ?? 0,
        name: _asString(json['name']) ?? 'Unknown user',
        email: _asString(json['email']) ?? '',
        phone: _asString(json['phone']),
        pointBalance: _asDouble(json['pointBalance']) ?? _asDouble(json['pointsBalance']) ?? 0,
        isVerified: json['isVerified'] as bool? ?? false,
        verificationStatus: _asString(json['verificationStatus']) ?? _asString(json['verification_status']),
        verificationReason: _asString(json['verificationReason']) ?? _asString(json['verification_reason']),
        registrationDate: _asDateTime(json['registrationDate']),
        isActive: json['isActive'] as bool? ?? true,
        userType: _asString(json['userType']) ?? 'user',
      );
}

class StationModel {
  final int stationId;
  final String name;
  final String? address;
  final double latitude;
  final double longitude;
  final int capacity;
  final int availableBikes;

  const StationModel({
    required this.stationId,
    required this.name,
    this.address,
    required this.latitude,
    required this.longitude,
    required this.capacity,
    required this.availableBikes,
  });

  factory StationModel.fromJson(Map<String, dynamic> json) => StationModel(
        stationId: _asInt(json['stationId']) ?? 0,
        name: _asString(json['name']) ?? 'Unknown station',
        address: _asString(json['address']),
        latitude: _asDouble(json['latitude']) ?? 0,
        longitude: _asDouble(json['longitude']) ?? 0,
        capacity: _asInt(json['capacity']) ?? 0,
        availableBikes: _asInt(json['availableBikes']) ?? 0,
      );
}

class SalesPointModel {
  final int salesPointId;
  final String name;
  final String? address;
  final double latitude;
  final double longitude;
  final bool isActive;

  const SalesPointModel({
    required this.salesPointId,
    required this.name,
    this.address,
    required this.latitude,
    required this.longitude,
    required this.isActive,
  });

  factory SalesPointModel.fromJson(Map<String, dynamic> json) => SalesPointModel(
        salesPointId: _asInt(json['salesPointId']) ?? 0,
        name: _asString(json['name']) ?? 'Unknown vendor',
        address: _asString(json['address']),
        latitude: _asDouble(json['latitude']) ?? 0,
        longitude: _asDouble(json['longitude']) ?? 0,
        isActive: json['isActive'] as bool? ?? false,
      );
}

class BikeModel {
  final int bikeId;
  final String? model;
  final String serialNumber;
  final int? currentStationId;
  final String? stationName;
  final double? latitude;
  final double? longitude;
  final String? nfcTag;
  final String? qrCode;
  final String status;
  final double? batteryLevel;

  const BikeModel({
    required this.bikeId,
    this.model,
    required this.serialNumber,
    this.currentStationId,
    this.stationName,
    this.latitude,
    this.longitude,
    this.nfcTag,
    this.qrCode,
    required this.status,
    this.batteryLevel,
  });

  String get displayName {
    if (model != null && model!.isNotEmpty) return model!;
    return 'Bike #$bikeId';
  }

  factory BikeModel.fromJson(Map<String, dynamic> json) => BikeModel(
        bikeId: _asInt(json['bikeId']) ?? 0,
        model: _asString(json['model']),
        serialNumber: _asString(json['serialNumber']) ?? _asString(json['qrCode']) ?? 'Unknown',
        currentStationId: _asInt(json['currentStationId']),
        stationName: _asString(json['stationName']),
        latitude: _asDouble(json['latitude']),
        longitude: _asDouble(json['longitude']),
        nfcTag: _asString(json['nfcTag']),
        qrCode: _asString(json['qrCode']),
        status: _asString(json['status']) ?? 'unknown',
        batteryLevel: _asDouble(json['batteryLevel']),
      );
}

class RentalModel {
  final int rentalId;
  final int? userId;
  final int? bikeId;
  final String? bikeModel;
  final int? startStationId;
  final String? startStationName;
  final int? endStationId;
  final String? endStationName;
  final DateTime? startTime;
  final DateTime? endTime;
  final int? durationMinutes;
  final double? pointsDeducted;
  final String status;

  const RentalModel({
    required this.rentalId,
    this.userId,
    this.bikeId,
    this.bikeModel,
    this.startStationId,
    this.startStationName,
    this.endStationId,
    this.endStationName,
    this.startTime,
    this.endTime,
    this.durationMinutes,
    this.pointsDeducted,
    required this.status,
  });

  bool get isOngoing {
    final normalized = status.toLowerCase();
    return normalized == 'ongoing' || normalized == 'active';
  }

  factory RentalModel.fromJson(Map<String, dynamic> json) => RentalModel(
        rentalId: _asInt(json['rentalId']) ?? 0,
        userId: _asInt(json['userId']),
        bikeId: _asInt(json['bikeId']),
        bikeModel: _asString(json['bikeModel']) ?? _asString(json['bikeSerialNumber']),
        startStationId: _asInt(json['startStationId']),
        startStationName: _asString(json['startStationName']),
        endStationId: _asInt(json['endStationId']),
        endStationName: _asString(json['endStationName']),
        startTime: _asDateTime(json['startTime']),
        endTime: _asDateTime(json['endTime']),
        durationMinutes: _asInt(json['durationMinutes']),
        pointsDeducted: _asDouble(json['pointsDeducted']),
        status: _asString(json['status']) ?? 'unknown',
      );
}

class PointTransactionModel {
  final int transactionId;
  final String? transactionRef;
  final double pointsAdded;
  final double? amountPaid;
  final String? paymentMethod;
  final DateTime? transactionDate;

  const PointTransactionModel({
    required this.transactionId,
    this.transactionRef,
    required this.pointsAdded,
    this.amountPaid,
    this.paymentMethod,
    this.transactionDate,
  });

  factory PointTransactionModel.fromJson(Map<String, dynamic> json) => PointTransactionModel(
        transactionId: _asInt(json['transactionId']) ?? 0,
        transactionRef: _asString(json['transactionRef']),
        pointsAdded: _asDouble(json['pointsAdded']) ?? 0,
        amountPaid: _asDouble(json['amountPaid']),
        paymentMethod: _asString(json['paymentMethod']),
        transactionDate: _asDateTime(json['transactionDate']),
      );
}

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double? _asDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

String? _asString(dynamic value) {
  if (value == null) return null;
  if (value is String) return value;
  return value.toString();
}

DateTime? _asDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  if (value is String) return DateTime.tryParse(value);
  return null;
}
