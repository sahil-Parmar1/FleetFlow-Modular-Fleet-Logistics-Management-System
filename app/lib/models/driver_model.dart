class DriverModel {
  final int id;
  final String fullName;
  final String? email;
  final String? phone;
  final String licenseNumber;
  final int licenseCategoryId;
  final String? licenseCategoryName;
  final String licenseExpiry;
  final String status;
  final double safetyScore;
  final bool? licenseValid;

  DriverModel({
    required this.id,
    required this.fullName,
    this.email,
    this.phone,
    required this.licenseNumber,
    required this.licenseCategoryId,
    this.licenseCategoryName,
    required this.licenseExpiry,
    required this.status,
    required this.safetyScore,
    this.licenseValid,
  });

  // factory DriverModel.fromJson(Map<String, dynamic> json) {
  //   return DriverModel(
  //     id: json['id'] as int,
  //     fullName: json['full_name'] as String? ?? json['fullName'] as String? ?? '',
  //     email: json['email'] as String?,
  //     phone: json['phone'] as String?,
  //     licenseNumber: json['license_number'] as String? ?? json['licenseNumber'] as String? ?? '',
  //     licenseCategoryId: json['license_category_id'] as int? ?? json['licenseCategoryId'] as int? ?? 0,
  //     licenseCategoryName: json['license_category_name'] as String? ?? json['licenseCategoryName'] as String?,
  //     licenseExpiry: json['license_expiry'] as String? ?? json['licenseExpiry'] as String? ?? '',
  //     status: json['status'] as String? ?? 'off_duty',
  //     safetyScore: (json['safety_score'] ?? json['safetyScore'] ?? 100).toDouble(),
  //     licenseValid: json['license_valid'] as bool? ?? json['licenseValid'] as bool?,
  //   );
  // }

  factory DriverModel.fromJson(Map<String, dynamic> json) {
    return DriverModel(
      id: json['id'] as int,
      fullName:
          json['full_name'] as String? ?? json['fullName'] as String? ?? '',
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      licenseNumber: json['license_number'] as String? ??
          json['licenseNumber'] as String? ??
          '',
      licenseCategoryId: json['license_category_id'] as int? ??
          json['licenseCategoryId'] as int? ??
          0,
      licenseCategoryName: json['license_category_name'] as String? ??
          json['licenseCategoryName'] as String?,
      licenseExpiry: json['license_expiry'] as String? ??
          json['licenseExpiry'] as String? ??
          '',
      status: json['status'] as String? ?? 'off_duty',
      safetyScore: (json['safety_score'] ?? json['safetyScore']) != null
          ? double.tryParse(
                  (json['safety_score'] ?? json['safetyScore']).toString()) ??
              100.0
          : 100.0,
      licenseValid: (json['license_valid'] ?? json['licenseValid']) != null
          ? (json['license_valid'] ?? json['licenseValid']) == true ||
              (json['license_valid'] ?? json['licenseValid']) == 1
          : null,
    );
  }

  bool get isAvailable =>
      (status == 'on_duty' || status == 'off_duty') && (licenseValid ?? true);
  bool get isOnTrip => status == 'on_trip';
  bool get isSuspended => status == 'suspended';
}
