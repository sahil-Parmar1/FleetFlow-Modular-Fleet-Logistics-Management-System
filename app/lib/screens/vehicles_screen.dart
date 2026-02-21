import 'dart:convert';
import 'package:fleetflow/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/api_config.dart';
import '../../models/vehicle_model.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/loading_state.dart';
import '../../widgets/status_pill.dart';
import '../models/user_model.dart';

class VehiclesScreen extends StatefulWidget {
  const VehiclesScreen({super.key});

  @override
  State<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends State<VehiclesScreen> {
  List<VehicleModel> _list = [];
  List<Map<String, dynamic>> _types = [];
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
      final [vRes, tRes] = await Future.wait([
        ApiService.get(ApiConfig.vehicles),
        ApiService.get(ApiConfig.vehicleTypes),
      ]);

      try {
        _user = await ApiService.getCurrentUser();
      } catch (e) {
        debugPrint(e.toString());
      }
      if (vRes.statusCode == 200) {
        final list = jsonDecode(vRes.body) as List;
        _list = list
            .map((e) => VehicleModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (tRes.statusCode == 200)
        _types = List<Map<String, dynamic>>.from(jsonDecode(tRes.body) as List);
    } catch (e) {
      _error = e.toString();
    }
    setState(() {
      _loading = false;
    });
  }

  void _showForm([VehicleModel? existing]) {
    final name = TextEditingController(text: existing?.name);
    final model = TextEditingController(text: existing?.model);
    final plate = TextEditingController(text: existing?.licensePlate);
    final capacity =
        TextEditingController(text: existing?.maxLoadCapacityKg.toString());
    final odometer =
        TextEditingController(text: existing?.odometerKm.toString());
    int? typeId = existing?.vehicleTypeId;
    String status = existing?.status ?? 'available';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return Container(
              decoration: const BoxDecoration(
                color: AppTheme.cardBg,
                borderRadius: BorderRadius.vertical(
                    top: Radius.circular(AppTheme.radiusXl)),
              ),
              padding:
                  EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppTheme.spacingLg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: AppTheme.outline,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Text(
                      existing == null ? 'Add Vehicle' : 'Edit Vehicle',
                      style: Theme.of(ctx)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                        controller: name,
                        decoration: const InputDecoration(labelText: 'Name *')),
                    const SizedBox(height: 12),
                    TextField(
                        controller: model,
                        decoration: const InputDecoration(labelText: 'Model')),
                    const SizedBox(height: 12),
                    TextField(
                        controller: plate,
                        decoration:
                            const InputDecoration(labelText: 'License Plate *'),
                        enabled: existing == null),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      value: typeId,
                      decoration:
                          const InputDecoration(labelText: 'Vehicle Type *'),
                      items: _types
                          .map((t) => DropdownMenuItem(
                              value: t['id'] as int,
                              child: Text(t['name'] as String)))
                          .toList(),
                      onChanged: (v) => setModal(() => typeId = v),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                        controller: capacity,
                        decoration: const InputDecoration(
                            labelText: 'Max Load Capacity (kg) *'),
                        keyboardType: TextInputType.number),
                    const SizedBox(height: 12),
                    TextField(
                        controller: odometer,
                        decoration:
                            const InputDecoration(labelText: 'Odometer (km)'),
                        keyboardType: TextInputType.number),
                    if (existing != null) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: status,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: [
                          'available',
                          'on_trip',
                          'in_shop',
                          'out_of_service'
                        ]
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) => setModal(() => status = v!),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                            child: OutlinedButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text('Cancel'))),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: () async {
                              if (name.text.isEmpty ||
                                  plate.text.isEmpty ||
                                  typeId == null ||
                                  capacity.text.isEmpty) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                    const SnackBar(
                                        content: Text('Fill required fields'),
                                        behavior: SnackBarBehavior.floating));
                                return;
                              }
                              try {
                                if (existing == null) {
                                  await ApiService.post(ApiConfig.vehicles, {
                                    'name': name.text,
                                    'model':
                                        model.text.isEmpty ? null : model.text,
                                    'license_plate': plate.text,
                                    'vehicle_type_id': typeId,
                                    'max_load_capacity_kg':
                                        double.tryParse(capacity.text) ?? 0,
                                    'odometer_km':
                                        double.tryParse(odometer.text) ?? 0,
                                  });
                                } else {
                                  await ApiService.patch(
                                      '${ApiConfig.vehicles}/${existing.id}', {
                                    'name': name.text,
                                    'model':
                                        model.text.isEmpty ? null : model.text,
                                    'vehicle_type_id': typeId,
                                    'max_load_capacity_kg':
                                        double.tryParse(capacity.text),
                                    'odometer_km':
                                        double.tryParse(odometer.text),
                                    'status': status,
                                  });
                                }
                                if (mounted) {
                                  Navigator.pop(ctx);
                                  _load();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text('Saved'),
                                          behavior: SnackBarBehavior.floating));
                                }
                              } catch (e) {
                                ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                                    content: Text(e.toString()),
                                    behavior: SnackBarBehavior.floating));
                              }
                            },
                            child: const Text('Save'),
                          ),
                        ),
                      ],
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
    if (_loading && _list.isEmpty)
      return const LoadingState(message: 'Loading vehicles…');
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
                Text('Vehicle Registry',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const Spacer(),
                if (role == 'manager')
                  FilledButton.icon(
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('Add Vehicle'),
                    onPressed: () => _showForm(),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _list.isEmpty
                ? const EmptyState(
                    icon: Icons.directions_car_rounded,
                    title: 'No vehicles yet',
                    subtitle: 'Add your first vehicle to get started.',
                    action: null,
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(AppTheme.spacingMd),
                    itemCount: _list.length,
                    itemBuilder: (_, i) {
                      final v = _list[i];
                      return Card(
                        margin:
                            const EdgeInsets.only(bottom: AppTheme.spacingSm),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceVariant,
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusSm),
                            ),
                            child: Icon(Icons.directions_car_rounded,
                                color: AppTheme.primary, size: 24),
                          ),
                          title: Text(v.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 15)),
                          subtitle: Text(
                            '${v.licensePlate} · ${v.vehicleTypeName ?? '-'} · ${v.maxLoadCapacityKg.toStringAsFixed(0)} kg',
                            style: Theme.of(context).textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              StatusPill(status: v.status, compact: true),
                              if (role == 'manager')
                                IconButton(
                                  icon:
                                      const Icon(Icons.edit_rounded, size: 22),
                                  onPressed: () => _showForm(v),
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
