import 'dart:convert';
import 'package:flutter/material.dart';
import '../../config/api_config.dart';
import '../../models/dashboard_kpis.dart';
import '../../models/vehicle_model.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/loading_state.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_pill.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardKpis? _kpis;
  List<VehicleModel> _vehicles = [];
  String? _filterType;
  String? _filterStatus;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final kpisRes = await ApiService.get(ApiConfig.dashboardKpis);
      final vehiclesRes = await ApiService.get(ApiConfig.dashboardVehicles, queryParams: {
        if (_filterType != null) 'type': _filterType!,
        if (_filterStatus != null) 'status': _filterStatus!,
      });
      if (kpisRes.statusCode == 200) {
        _kpis = DashboardKpis.fromJson(jsonDecode(kpisRes.body) as Map<String, dynamic>);
      }
      if (vehiclesRes.statusCode == 200) {
        final list = jsonDecode(vehiclesRes.body) as List;
        _vehicles = list.map((e) => VehicleModel.fromJson(e as Map<String, dynamic>)).toList();
      }
    } catch (e) {
      _error = e.toString();
    }
    setState(() { _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _kpis == null) {
      return const LoadingState(message: 'Loading dashboard…');
    }
    if (_error != null) {
      return ErrorState(message: _error!, onRetry: _load);
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title: 'At a glance'),
            const SizedBox(height: AppTheme.spacingSm),
            _KpiGrid(kpis: _kpis!),
            const SizedBox(height: AppTheme.spacingLg),
            SectionHeader(
              title: 'Filters',
              trailing: (_filterType != null || _filterStatus != null)
                  ? TextButton.icon(
                      onPressed: () => setState(() { _filterType = null; _filterStatus = null; _load(); }),
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      label: const Text('Clear'),
                    )
                  : null,
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterChip(
                  label: 'Type',
                  value: _filterType,
                  options: const ['Truck', 'Van', 'Bike'],
                  onSelected: (v) => setState(() { _filterType = v; _load(); }),
                ),
                _FilterChip(
                  label: 'Status',
                  value: _filterStatus,
                  options: const ['available', 'on_trip', 'in_shop'],
                  onSelected: (v) => setState(() { _filterStatus = v; _load(); }),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingLg),
            SectionHeader(title: 'Vehicles'),
            const SizedBox(height: AppTheme.spacingSm),
            if (_vehicles.isEmpty)
              const EmptyState(
                icon: Icons.directions_car_rounded,
                title: 'No vehicles match filters',
                subtitle: 'Clear filters or add vehicles in the Vehicles tab.',
              )
            else
              ..._vehicles.map(
                (v) => Padding(
                  padding: const EdgeInsets.only(bottom: AppTheme.spacingSm),
                  child: _VehicleListTile(vehicle: v),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  final DashboardKpis kpis;

  const _KpiGrid({required this.kpis});

  @override
  Widget build(BuildContext context) {
    final items = [
      _KpiItem('Active Fleet', '${kpis.activeFleet}', Icons.local_shipping_rounded, AppTheme.statusOnTrip),
      _KpiItem('In Shop', '${kpis.maintenanceAlerts}', Icons.build_rounded, AppTheme.statusInShop),
      _KpiItem('Utilization', '${kpis.utilizationRate}%', Icons.pie_chart_rounded, AppTheme.accent),
      _KpiItem('Pending Cargo', '${kpis.pendingCargo}', Icons.inventory_2_rounded, AppTheme.primary),
      _KpiItem('Total Fleet', '${kpis.totalFleet}', Icons.directions_car_rounded, AppTheme.statusAvailable),
    ];
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.35,
      children: items.map((e) => _KpiCard(item: e)).toList(),
    );
  }
}

class _KpiItem {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  _KpiItem(this.title, this.value, this.icon, this.color);
}

class _KpiCard extends StatelessWidget {
  final _KpiItem item;

  const _KpiCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: item.color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: Icon(item.icon, color: item.color, size: 26),
            ),
            const SizedBox(height: 8),
            Text(
              item.value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.onSurface,
                  ),
            ),
            Text(
              item.title,
              style: Theme.of(context).textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final String? value;
  final List<String> options;
  final ValueChanged<String?> onSelected;

  const _FilterChip({
    required this.label,
    required this.value,
    required this.options,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label: ', style: Theme.of(context).textTheme.bodySmall),
        ...options.map(
          (opt) => Padding(
            padding: const EdgeInsets.only(right: 6),
            child: FilterChip(
              label: Text(opt),
              selected: value == opt,
              onSelected: (_) => onSelected(value == opt ? null : opt),
              selectedColor: AppTheme.surfaceVariant,
              checkmarkColor: AppTheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _VehicleListTile extends StatelessWidget {
  final VehicleModel vehicle;

  const _VehicleListTile({required this.vehicle});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.surfaceVariant,
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          ),
          child: Icon(Icons.directions_car_rounded, color: AppTheme.primary, size: 24),
        ),
        title: Text(
          vehicle.name,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
        subtitle: Text(
          '${vehicle.licensePlate} · ${vehicle.vehicleTypeName ?? '-'} · ${vehicle.maxLoadCapacityKg.toStringAsFixed(0)} kg',
          style: Theme.of(context).textTheme.bodySmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: StatusPill(status: vehicle.status, compact: true),
      ),
    );
  }
}
