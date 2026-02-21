class VehicleModel {
  final int id;
  final String name;
  final String? model;
  final String licensePlate;
  final int vehicleTypeId;
  final String? vehicleTypeName;
  final double maxLoadCapacityKg;
  final double odometerKm;
  final String status;
  final double? acquisitionCost;
  final String? acquiredAt;

  VehicleModel({
    required this.id,
    required this.name,
    this.model,
    required this.licensePlate,
    required this.vehicleTypeId,
    this.vehicleTypeName,
    required this.maxLoadCapacityKg,
    required this.odometerKm,
    required this.status,
    this.acquisitionCost,
    this.acquiredAt,
  });

  factory VehicleModel.fromJson(Map<String, dynamic> json) {
    double _toDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is num) return value.toDouble();
      return double.tryParse(value.toString()) ?? 0.0;
    }

    int _toInt(dynamic value) {
      if (value == null) return 0;
      if (value is int) return value;
      return int.tryParse(value.toString()) ?? 0;
    }

    return VehicleModel(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '',
      model: json['model']?.toString(),
      licensePlate: json['license_plate']?.toString() ??
          json['licensePlate']?.toString() ??
          '',
      vehicleTypeId: _toInt(json['vehicle_type_id'] ?? json['vehicleTypeId']),
      vehicleTypeName: json['vehicle_type_name']?.toString() ??
          json['vehicleTypeName']?.toString(),
      maxLoadCapacityKg:
          _toDouble(json['max_load_capacity_kg'] ?? json['maxLoadCapacityKg']),
      odometerKm: _toDouble(json['odometer_km'] ?? json['odometerKm']),
      status: json['status']?.toString() ?? 'available',
      acquisitionCost:
          json['acquisition_cost'] != null || json['acquisitionCost'] != null
              ? _toDouble(json['acquisition_cost'] ?? json['acquisitionCost'])
              : null,
      acquiredAt:
          json['acquired_at']?.toString() ?? json['acquiredAt']?.toString(),
    );
  }

  bool get isAvailable => status == 'available';
  bool get isOnTrip => status == 'on_trip';
  bool get isInShop => status == 'in_shop';
  bool get isOutOfService => status == 'out_of_service';
}
