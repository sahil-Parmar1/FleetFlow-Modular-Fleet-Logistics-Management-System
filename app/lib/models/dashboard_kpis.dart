class DashboardKpis {
  final int activeFleet;
  final int maintenanceAlerts;
  final int utilizationRate;
  final int pendingCargo;
  final int totalFleet;

  DashboardKpis({
    required this.activeFleet,
    required this.maintenanceAlerts,
    required this.utilizationRate,
    required this.pendingCargo,
    required this.totalFleet,
  });

  factory DashboardKpis.fromJson(Map<String, dynamic> json) {
    return DashboardKpis(
      activeFleet: (json['activeFleet'] ?? json['active_fleet'] ?? 0) as int,
      maintenanceAlerts: (json['maintenanceAlerts'] ?? json['maintenance_alerts'] ?? 0) as int,
      utilizationRate: (json['utilizationRate'] ?? json['utilization_rate'] ?? 0) as int,
      pendingCargo: (json['pendingCargo'] ?? json['pending_cargo'] ?? 0) as int,
      totalFleet: (json['totalFleet'] ?? json['total_fleet'] ?? 0) as int,
    );
  }
}
