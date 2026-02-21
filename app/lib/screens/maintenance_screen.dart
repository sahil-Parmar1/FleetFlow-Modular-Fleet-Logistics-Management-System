import 'dart:convert';
import 'package:flutter/material.dart';
import '../../config/api_config.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/error_state.dart';
import '../../widgets/loading_state.dart';
import '../../widgets/status_pill.dart';
import '../models/user_model.dart';
import 'package:fleetflow/providers/auth_provider.dart';

import 'package:provider/provider.dart';

class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  List<dynamic> _logs = [];
  List<dynamic> _vehicles = [];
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
      final [logsRes, vehiclesRes] = await Future.wait([
        ApiService.get(ApiConfig.maintenance),
        ApiService.get(ApiConfig.vehicles),
      ]);
      try {
        _user = await ApiService.getCurrentUser();
      } catch (e) {
        debugPrint(e.toString());
      }
      if (logsRes.statusCode == 200) _logs = jsonDecode(logsRes.body) as List;
      if (vehiclesRes.statusCode == 200)
        _vehicles = jsonDecode(vehiclesRes.body) as List;
    } catch (e) {
      _error = e.toString();
    }
    setState(() {
      _loading = false;
    });
  }

  void _showAddForm() {
    int? vehicleId;
    String type = 'reactive';
    final desc = TextEditingController();
    final cost = TextEditingController();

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
                    const Text('Add Service Log',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      value: vehicleId,
                      decoration: const InputDecoration(labelText: 'Vehicle *'),
                      items: _vehicles
                          .where((v) =>
                              (v['status'] == 'available' ||
                                  v['status'] == 'in_shop') &&
                              v['status'] != 'out_of_service')
                          .map((v) => DropdownMenuItem(
                              value: v['id'] as int,
                              child:
                                  Text('${v['name']} (${v['license_plate']})')))
                          .toList(),
                      onChanged: (v) => setModal(() => vehicleId = v),
                    ),
                    DropdownButtonFormField<String>(
                      value: type,
                      decoration: const InputDecoration(labelText: 'Type'),
                      items: ['preventative', 'reactive', 'inspection']
                          .map(
                              (s) => DropdownMenuItem(value: s, child: Text(s)))
                          .toList(),
                      onChanged: (v) => setModal(() => type = v!),
                    ),
                    TextField(
                        controller: desc,
                        decoration:
                            const InputDecoration(labelText: 'Description')),
                    TextField(
                        controller: cost,
                        decoration: const InputDecoration(labelText: 'Cost'),
                        keyboardType: TextInputType.number),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () async {
                        if (vehicleId == null) {
                          ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                              content: Text('Select a vehicle')));
                          return;
                        }
                        try {
                          await ApiService.post(ApiConfig.maintenance, {
                            'vehicle_id': vehicleId,
                            'type': type,
                            'description': desc.text.isEmpty ? null : desc.text,
                            'cost': double.tryParse(cost.text) ?? 0,
                          });
                          if (mounted) {
                            Navigator.pop(ctx);
                            _load();
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Vehicle status set to In Shop. Log added.')));
                          }
                        } catch (e) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(content: Text(e.toString())));
                        }
                      },
                      child: const Text('Add (vehicle → In Shop)'),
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
    if (_loading && _logs.isEmpty)
      return const LoadingState(message: 'Loading maintenance…');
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
                Text('Service Logs',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const Spacer(),
                if (role == 'manager')
                  FilledButton.icon(
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('Add Service Log'),
                    onPressed: _showAddForm,
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(AppTheme.spacingMd),
              itemCount: _logs.length,
              itemBuilder: (_, i) {
                final m = _logs[i] as Map<String, dynamic>;
                final status = m['status'] as String? ?? '';
                return Card(
                  margin: const EdgeInsets.only(bottom: AppTheme.spacingSm),
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceVariant,
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Icon(Icons.build_rounded,
                          color: AppTheme.statusInShop, size: 22),
                    ),
                    title: Text(
                        m['vehicle_name'] ?? m['vehicleName'] ?? 'Vehicle',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                        '${m['type']} · ${m['description'] ?? '-'} · Cost: ${m['cost'] ?? 0}',
                        style: Theme.of(context).textTheme.bodySmall),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StatusPill(status: status, compact: true),
                        if (role == 'manager')
                          if (status != 'completed')
                            IconButton(
                              icon: const Icon(Icons.check_circle_rounded),
                              onPressed: () async {
                                try {
                                  await ApiService.patch(
                                      '${ApiConfig.maintenance}/${m['id']}',
                                      {'status': 'completed'});
                                  if (mounted) {
                                    _load();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text(
                                                'Marked completed. Vehicle back to Available if no other open logs.')));
                                  }
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(e.toString())));
                                }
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
