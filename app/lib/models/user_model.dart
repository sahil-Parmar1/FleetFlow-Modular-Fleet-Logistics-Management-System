class UserModel {
  final int id;
  final String email;
  final String fullName;
  final String role;

  UserModel({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int,
      email: json['email'] as String,
      fullName: json['fullName'] as String? ?? json['full_name'] as String? ?? '',
      role: json['role'] as String,
    );
  }

  bool get isManager => role == 'manager';
  bool get isDispatcher => role == 'dispatcher';
  bool get isSafetyOfficer => role == 'safety_officer';
  bool get isFinancialAnalyst => role == 'financial_analyst';
}
