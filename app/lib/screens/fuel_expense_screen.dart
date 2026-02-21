import 'dart:convert';
import 'package:flutter/material.dart';
import '../../config/api_config.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/error_state.dart';
import '../../widgets/loading_state.dart';
import '../models/user_model.dart';
import 'package:fleetflow/providers/auth_provider.dart';

import 'package:provider/provider.dart';

class FuelExpenseScreen extends StatefulWidget {
  const FuelExpenseScreen({super.key});

  @override
  State<FuelExpenseScreen> createState() => _FuelExpenseScreenState();
}

class _FuelExpenseScreenState extends State<FuelExpenseScreen>
    with SingleTickerProviderStateMixin {
  List<dynamic> _fuelLogs = [];
  List<dynamic> _vehicles = [];
  List<dynamic> _operationalCosts = [];
  bool _loading = true;
  String? _error;
  late TabController _tabController;
  UserModel? _user;
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiService.get(ApiConfig.fuel),
        ApiService.get(ApiConfig.vehicles),
        ApiService.get(ApiConfig.analyticsOperationalCost),
      ]);
      try {
        _user = await ApiService.getCurrentUser();
      } catch (e) {
        debugPrint(e.toString());
      }
      if (results[0].statusCode == 200)
        _fuelLogs = jsonDecode(results[0].body) as List;
      if (results[1].statusCode == 200)
        _vehicles = jsonDecode(results[1].body) as List;
      if (results[2].statusCode == 200)
        _operationalCosts = jsonDecode(results[2].body) as List;
    } catch (e) {
      _error = e.toString();
    }
    setState(() {
      _loading = false;
    });
  }

  void _showAddFuel() {
    int? vehicleId;
    final liters = TextEditingController();
    final totalCost = TextEditingController();
    final odometer = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return Padding(
              padding:
                  EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Log Fuel',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      value: vehicleId,
                      decoration: const InputDecoration(labelText: 'Vehicle *'),
                      items: _vehicles
                          .map((v) => DropdownMenuItem(
                              value: v['id'] as int,
                              child:
                                  Text('${v['name']} (${v['license_plate']})')))
                          .toList(),
                      onChanged: (v) => setModal(() => vehicleId = v),
                    ),
                    TextField(
                        controller: liters,
                        decoration:
                            const InputDecoration(labelText: 'Liters *'),
                        keyboardType: TextInputType.number),
                    TextField(
                        controller: totalCost,
                        decoration:
                            const InputDecoration(labelText: 'Total Cost *'),
                        keyboardType: TextInputType.number),
                    TextField(
                        controller: odometer,
                        decoration:
                            const InputDecoration(labelText: 'Odometer (km)'),
                        keyboardType: TextInputType.number),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () async {
                        if (vehicleId == null ||
                            liters.text.isEmpty ||
                            totalCost.text.isEmpty) {
                          ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                              content: Text(
                                  'Vehicle, liters and total cost required')));
                          return;
                        }
                        try {
                          await ApiService.post(ApiConfig.fuel, {
                            'vehicle_id': vehicleId,
                            'liters': double.parse(liters.text),
                            'total_cost': double.parse(totalCost.text),
                            'odometer_km': odometer.text.isEmpty
                                ? null
                                : double.tryParse(odometer.text),
                          });
                          if (mounted) {
                            Navigator.pop(ctx);
                            _load();
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Fuel log added')));
                          }
                        } catch (e) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(content: Text(e.toString())));
                        }
                      },
                      child: const Text('Save'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _fuelLogs.isEmpty && _operationalCosts.isEmpty)
      return const LoadingState(message: 'Loading…');
    if (_error != null) return ErrorState(message: _error!, onRetry: _load);

    final auth = context.watch<AuthProvider>();
    dynamic user = auth.user;
    String role = user.role;
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(
              horizontal: AppTheme.spacingMd, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.surfaceVariant.withOpacity(0.5),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          child: TabBar(
            controller: _tabController,
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            tabs: [
              Tab(
                  text: 'Fuel Logs',
                  icon: Icon(Icons.local_gas_station_rounded, size: 22)),
              Tab(
                  text: 'Costs',
                  icon: Icon(Icons.attach_money_rounded, size: 22)),
              if (role == 'manager' || role == "dispatcher")
                Tab(icon: Icon(Icons.add_rounded), text: 'Add'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              RefreshIndicator(
                onRefresh: _load,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _fuelLogs.length,
                  itemBuilder: (_, i) {
                    final f = _fuelLogs[i] as Map<String, dynamic>;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        leading: Icon(Icons.local_gas_station_rounded,
                            color: AppTheme.primary, size: 24),
                        title: Text(
                            f['vehicle_name'] ?? f['vehicleName'] ?? 'Vehicle',
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                            '${f['liters']} L · ${f['total_cost'] ?? f['totalCost']} · ${f['fueled_at'] ?? f['fueledAt']}',
                            style: Theme.of(context).textTheme.bodySmall),
                      ),
                    );
                  },
                ),
              ),
              RefreshIndicator(
                onRefresh: _load,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _operationalCosts.length,
                  itemBuilder: (_, i) {
                    final o = _operationalCosts[i] as Map<String, dynamic>;
                    final total = (o['total_operational_cost'] ??
                            o['totalOperationalCost'] ??
                            0)
                        .toDouble();
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(o['name'] ?? 'Vehicle'),
                        subtitle: Text('Fuel + Maintenance = Total'),
                        trailing: Text('${total.toStringAsFixed(2)}',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primary)),
                      ),
                    );
                  },
                ),
              ),
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                        'Add a fuel log to record liters, cost and date.'),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('Log Fuel'),
                      onPressed: _showAddFuel,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
