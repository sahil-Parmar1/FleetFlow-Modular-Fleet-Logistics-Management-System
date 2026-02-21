import 'dart:convert';
import 'package:flutter/material.dart';
import '../../config/api_config.dart';
import '../../models/trip_model.dart';
import '../../models/vehicle_model.dart';
import '../../models/driver_model.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/loading_state.dart';
import '../../widgets/status_pill.dart';
import '../models/user_model.dart';
import 'package:fleetflow/providers/auth_provider.dart';

import 'package:provider/provider.dart';

class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key});

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  List<TripModel> _trips = [];
  List<VehicleModel> _availableVehicles = [];
  List<DriverModel> _availableDrivers = [];
  bool _loading = true;
  String? _error;
  UserModel? _user;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiService.get(ApiConfig.trips),
        ApiService.get(ApiConfig.vehiclesAvailable),
        ApiService.get(ApiConfig.driversAvailable),
      ]);
      try {
        _user = await ApiService.getCurrentUser();
      } catch (e) {
        debugPrint(e.toString());
      }
      if (results[0].statusCode == 200) {
        final list = jsonDecode(results[0].body) as List;
        _trips = list
            .map((e) => TripModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (results[1].statusCode == 200) {
        final list = jsonDecode(results[1].body) as List;
        _availableVehicles = list
            .map((e) => VehicleModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (results[2].statusCode == 200) {
        final list = jsonDecode(results[2].body) as List;
        _availableDrivers = list
            .map((e) => DriverModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      _error = e.toString();
    }
    setState(() {
      _loading = false;
    });
  }

  void _showCreateTrip() {
    int? vehicleId;
    int? driverId;
    final cargoKg = TextEditingController();
    final origin = TextEditingController();
    final destination = TextEditingController();
    VehicleModel? selectedVehicle;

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
                    const Text('Create Trip',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      value: vehicleId,
                      decoration: const InputDecoration(labelText: 'Vehicle *'),
                      items: _availableVehicles
                          .map((v) => DropdownMenuItem(
                              value: v.id,
                              child: Text(
                                  '${v.name} (${v.licensePlate}) ${v.maxLoadCapacityKg}kg')))
                          .toList(),
                      onChanged: (v) {
                        setModal(() {
                          vehicleId = v;
                          selectedVehicle =
                              _availableVehicles.firstWhere((e) => e.id == v);
                        });
                      },
                    ),
                    DropdownButtonFormField<int>(
                      value: driverId,
                      decoration: const InputDecoration(labelText: 'Driver *'),
                      items: _availableDrivers
                          .map((d) => DropdownMenuItem(
                              value: d.id,
                              child: Text(
                                  '${d.fullName} (${d.licenseCategoryName})')))
                          .toList(),
                      onChanged: (v) => setModal(() => driverId = v),
                    ),
                    TextField(
                      controller: cargoKg,
                      decoration: const InputDecoration(
                          labelText: 'Cargo Weight (kg) *'),
                      keyboardType: TextInputType.number,
                    ),
                    if (selectedVehicle != null)
                      Text(
                          'Max capacity: ${selectedVehicle!.maxLoadCapacityKg} kg',
                          style: TextStyle(
                              color: Colors.grey.shade600, fontSize: 12)),
                    TextField(
                        controller: origin,
                        decoration: const InputDecoration(labelText: 'Origin')),
                    TextField(
                        controller: destination,
                        decoration:
                            const InputDecoration(labelText: 'Destination')),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () async {
                        final kg = double.tryParse(cargoKg.text);
                        if (vehicleId == null ||
                            driverId == null ||
                            kg == null) {
                          ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                              content: Text(
                                  'Select vehicle, driver and enter cargo weight')));
                          return;
                        }
                        if (selectedVehicle != null &&
                            kg > selectedVehicle!.maxLoadCapacityKg) {
                          ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                              content: Text(
                                  'Cargo weight exceeds max capacity (${selectedVehicle!.maxLoadCapacityKg} kg)')));
                          return;
                        }
                        try {
                          await ApiService.post(ApiConfig.trips, {
                            'vehicle_id': vehicleId,
                            'driver_id': driverId,
                            'cargo_weight_kg': kg,
                            'origin': origin.text.isEmpty ? null : origin.text,
                            'destination': destination.text.isEmpty
                                ? null
                                : destination.text,
                          });
                          if (mounted) {
                            Navigator.pop(ctx);
                            _load();
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Trip created')));
                          }
                        } catch (e) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(content: Text(e.toString())));
                        }
                      },
                      child: const Text('Create Trip'),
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

  Future<void> _updateTripStatus(TripModel trip, String status,
      {double? odometerEnd}) async {
    try {
      final body = <String, dynamic>{'status': status};
      if (odometerEnd != null) body['odometer_end'] = odometerEnd;
      await ApiService.patch('${ApiConfig.trips}/${trip.id}', body);
      if (mounted) {
        _load();
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Updated')));
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _trips.isEmpty)
      return const LoadingState(message: 'Loading trips…');
    if (_error != null) return ErrorState(message: _error!, onRetry: _load);
    final auth = context.watch<AuthProvider>();
    dynamic user = auth.user;
    String role = user.role;
    return RefreshIndicator(
      onRefresh: _load,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppTheme.spacingMd, AppTheme.spacingSm, AppTheme.spacingMd, 0),
            child: Row(
              children: [
                Text('Trip Dispatcher',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const Spacer(),
                if (role == 'manager' || role == "dispatcher")
                  FilledButton.icon(
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('New Trip'),
                    onPressed:
                        _availableVehicles.isEmpty || _availableDrivers.isEmpty
                            ? null
                            : _showCreateTrip,
                  ),
              ],
            ),
          ),
          Expanded(
            child: _trips.isEmpty
                ? const EmptyState(
                    icon: Icons.route_rounded,
                    title: 'No trips yet',
                    subtitle:
                        'Create a trip by selecting an available vehicle and driver.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(AppTheme.spacingMd),
                    itemCount: _trips.length,
                    itemBuilder: (_, i) {
                      final t = _trips[i];
                      return Card(
                        margin:
                            const EdgeInsets.only(bottom: AppTheme.spacingSm),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceVariant,
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusSm),
                            ),
                            child: Icon(Icons.route_rounded,
                                color: AppTheme.primary, size: 22),
                          ),
                          title: Text(
                            '${t.origin ?? '—'} → ${t.destination ?? '—'}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          subtitle: Text(
                            '${t.vehicleName} · ${t.driverName} · ${t.cargoWeightKg.toStringAsFixed(0)} kg',
                            style: Theme.of(context).textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              StatusPill(status: t.status, compact: true),
                              if (role == 'manager' || role == "dispatcher")
                                PopupMenuButton<String>(
                                  onSelected: (s) async {
                                    if (s == 'dispatched')
                                      await _updateTripStatus(t, 'dispatched');
                                    else if (s == 'completed') {
                                      final odometer = TextEditingController();
                                      final ok = await showDialog<bool>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: const Text('Complete Trip'),
                                          content: TextField(
                                            controller: odometer,
                                            decoration: const InputDecoration(
                                                labelText:
                                                    'Final Odometer (km)'),
                                            keyboardType: TextInputType.number,
                                          ),
                                          actions: [
                                            TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx, false),
                                                child: const Text('Cancel')),
                                            FilledButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx, true),
                                                child: const Text('Complete')),
                                          ],
                                        ),
                                      );
                                      if (ok == true && mounted)
                                        await _updateTripStatus(t, 'completed',
                                            odometerEnd:
                                                double.tryParse(odometer.text));
                                    } else if (s == 'cancelled')
                                      await _updateTripStatus(t, 'cancelled');
                                  },
                                  itemBuilder: (_) {
                                    final items = <PopupMenuItem<String>>[];
                                    if (t.isDraft) {
                                      items.add(const PopupMenuItem(
                                          value: 'dispatched',
                                          child: Text('Dispatch')));
                                      items.add(const PopupMenuItem(
                                          value: 'cancelled',
                                          child: Text('Cancel')));
                                    }
                                    if (t.isDispatched) {
                                      items.add(const PopupMenuItem(
                                          value: 'completed',
                                          child: Text('Mark Completed')));
                                      items.add(const PopupMenuItem(
                                          value: 'cancelled',
                                          child: Text('Cancel')));
                                    }
                                    return items;
                                  },
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
