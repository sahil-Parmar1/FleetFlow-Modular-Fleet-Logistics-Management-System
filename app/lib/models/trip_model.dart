class TripModel {
  final int id;
  final int vehicleId;
  final int driverId;
  final int? cargoId;
  final double cargoWeightKg;
  final String? origin;
  final String? destination;
  final String status;
  final double? odometerStart;
  final double? odometerEnd;
  final String? dispatchedAt;
  final String? completedAt;
  final String? vehicleName;
  final String? licensePlate;
  final double? maxLoadCapacityKg;
  final String? driverName;

  TripModel({
    required this.id,
    required this.vehicleId,
    required this.driverId,
    this.cargoId,
    required this.cargoWeightKg,
    this.origin,
    this.destination,
    required this.status,
    this.odometerStart,
    this.odometerEnd,
    this.dispatchedAt,
    this.completedAt,
    this.vehicleName,
    this.licensePlate,
    this.maxLoadCapacityKg,
    this.driverName,
  });

  // factory TripModel.fromJson(Map<String, dynamic> json) {
  //   return TripModel(
  //     id: json['id'] as int,
  //     vehicleId: json['vehicle_id'] as int? ?? json['vehicleId'] as int? ?? 0,
  //     driverId: json['driver_id'] as int? ?? json['driverId'] as int? ?? 0,
  //     cargoId: json['cargo_id'] as int? ?? json['cargoId'] as int?,
  //     cargoWeightKg:
  //         (json['cargo_weight_kg'] ?? json['cargoWeightKg'] ?? 0).toDouble(),
  //     origin: json['origin'] as String?,
  //     destination: json['destination'] as String?,
  //     status: json['status'] as String? ?? 'draft',
  //     odometerStart: (json['odometer_start'] ?? json['odometerStart']) != null
  //         ? (json['odometer_start'] ?? json['odometerStart']).toDouble()
  //         : null,
  //     odometerEnd: (json['odometer_end'] ?? json['odometerEnd']) != null
  //         ? (json['odometer_end'] ?? json['odometerEnd']).toDouble()
  //         : null,
  //     dispatchedAt:
  //         json['dispatched_at'] as String? ?? json['dispatchedAt'] as String?,
  //     completedAt:
  //         json['completed_at'] as String? ?? json['completedAt'] as String?,
  //     vehicleName:
  //         json['vehicle_name'] as String? ?? json['vehicleName'] as String?,
  //     licensePlate:
  //         json['license_plate'] as String? ?? json['licensePlate'] as String?,
  //     maxLoadCapacityKg:
  //         (json['max_load_capacity_kg'] ?? json['maxLoadCapacityKg']) != null
  //             ? (json['max_load_capacity_kg'] ?? json['maxLoadCapacityKg'])
  //                 .toDouble()
  //             : null,
  //     driverName:
  //         json['driver_name'] as String? ?? json['driverName'] as String?,
  //   );
  // }

  factory TripModel.fromJson(Map<String, dynamic> json) {
    double? _toDouble(dynamic value) {
      if (value == null) return null;
      if (value is num) return value.toDouble();
      return double.tryParse(value.toString());
    }

    int _toInt(dynamic value) {
      if (value == null) return 0;
      if (value is int) return value;
      return int.tryParse(value.toString()) ?? 0;
    }

    return TripModel(
      id: _toInt(json['id']),
      vehicleId: _toInt(json['vehicle_id'] ?? json['vehicleId']),
      driverId: _toInt(json['driver_id'] ?? json['driverId']),
      cargoId: json['cargo_id'] ?? json['cargoId'],
      cargoWeightKg:
          _toDouble(json['cargo_weight_kg'] ?? json['cargoWeightKg']) ?? 0.0,
      origin: json['origin'] as String?,
      destination: json['destination'] as String?,
      status: json['status'] as String? ?? 'draft',
      odometerStart: _toDouble(json['odometer_start'] ?? json['odometerStart']),
      odometerEnd: _toDouble(json['odometer_end'] ?? json['odometerEnd']),
      dispatchedAt:
          json['dispatched_at'] as String? ?? json['dispatchedAt'] as String?,
      completedAt:
          json['completed_at'] as String? ?? json['completedAt'] as String?,
      vehicleName:
          json['vehicle_name'] as String? ?? json['vehicleName'] as String?,
      licensePlate:
          json['license_plate'] as String? ?? json['licensePlate'] as String?,
      maxLoadCapacityKg:
          _toDouble(json['max_load_capacity_kg'] ?? json['maxLoadCapacityKg']),
      driverName:
          json['driver_name'] as String? ?? json['driverName'] as String?,
    );
  }

  bool get isDraft => status == 'draft';
  bool get isDispatched => status == 'dispatched' || status == 'in_progress';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';
}
