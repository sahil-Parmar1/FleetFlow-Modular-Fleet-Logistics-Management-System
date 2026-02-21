class ApiConfig {
  static const String baseUrl = 'http://localhost:4000/api';
  static const String authLogin = '$baseUrl/auth/login';
  static const String authRegister = '$baseUrl/auth/register';
  static const String authRoles = '$baseUrl/auth/roles';
  static const String authMe = '$baseUrl/auth/me';
  static const String authForgotPassword = '$baseUrl/auth/forgot-password';
  static const String dashboardKpis = '$baseUrl/dashboard/kpis';
  static const String dashboardVehicles = '$baseUrl/dashboard/vehicles';
  static const String vehicleTypes = '$baseUrl/dashboard/vehicle-types';
  static const String vehicles = '$baseUrl/vehicles';
  static const String vehiclesAvailable = '$baseUrl/vehicles/available';
  static const String drivers = '$baseUrl/drivers';
  static const String driversAvailable = '$baseUrl/drivers/available';
  static const String cargo = '$baseUrl/cargo';
  static const String trips = '$baseUrl/trips';
  static const String maintenance = '$baseUrl/maintenance';
  static const String fuel = '$baseUrl/fuel';
  static const String expenses = '$baseUrl/expenses';
  static const String analyticsFuelEfficiency = '$baseUrl/analytics/fuel-efficiency';
  static const String analyticsVehicleRoi = '$baseUrl/analytics/vehicle-roi';
  static const String analyticsOperationalCost = '$baseUrl/analytics/operational-cost';
  static const String analyticsExportCsv = '$baseUrl/analytics/export/csv';
  static const String licenseCategories = '$baseUrl/license-categories';
}
