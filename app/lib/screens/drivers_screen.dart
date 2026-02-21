import 'dart:convert';
import 'package:flutter/material.dart';
import '../../config/api_config.dart';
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

class DriversScreen extends StatefulWidget {
  const DriversScreen({super.key});

  @override
  State<DriversScreen> createState() => _DriversScreenState();
}

class _DriversScreenState extends State<DriversScreen> {
  List<DriverModel> _list = [];
  List<dynamic> _licenseCategories = [];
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
      final [dRes, lRes] = await Future.wait([
        ApiService.get(ApiConfig.drivers),
        ApiService.get(ApiConfig.licenseCategories),
      ]);
      try {
        _user = await ApiService.getCurrentUser();
      } catch (e) {
        debugPrint(e.toString());
      }
      if (dRes.statusCode == 200) {
        final list = jsonDecode(dRes.body) as List;
        _list = list
            .map((e) => DriverModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (lRes.statusCode == 200)
        _licenseCategories = jsonDecode(lRes.body) as List;
    } catch (e) {
      _error = e.toString();
    }
    setState(() {
      _loading = false;
    });
  }

  void _showForm([DriverModel? existing]) {
    final name = TextEditingController(text: existing?.fullName);
    final email = TextEditingController(text: existing?.email);
    final phone = TextEditingController(text: existing?.phone);
    final licenseNum = TextEditingController(text: existing?.licenseNumber);
    final expiry = TextEditingController(text: existing?.licenseExpiry);
    final safety =
        TextEditingController(text: existing?.safetyScore.toString());
    int? categoryId = existing?.licenseCategoryId;
    String status = existing?.status ?? 'off_duty';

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
                    Text(existing == null ? 'Add Driver' : 'Edit Driver',
                        style: Theme.of(ctx).textTheme.titleLarge),
                    const SizedBox(height: 16),
                    TextField(
                        controller: name,
                        decoration:
                            const InputDecoration(labelText: 'Full Name *')),
                    TextField(
                        controller: email,
                        decoration: const InputDecoration(labelText: 'Email'),
                        keyboardType: TextInputType.emailAddress),
                    TextField(
                        controller: phone,
                        decoration: const InputDecoration(labelText: 'Phone')),
                    TextField(
                        controller: licenseNum,
                        decoration: const InputDecoration(
                            labelText: 'License Number *')),
                    DropdownButtonFormField<int>(
                      value: categoryId,
                      decoration: const InputDecoration(
                          labelText: 'License Category *'),
                      items: _licenseCategories
                          .map((c) => DropdownMenuItem(
                              value: c['id'] as int,
                              child: Text(c['name'] as String)))
                          .toList(),
                      onChanged: (v) => setModal(() => categoryId = v),
                    ),
                    TextField(
                        controller: expiry,
                        decoration: const InputDecoration(
                            labelText: 'License Expiry (YYYY-MM-DD) *')),
                    TextField(
                        controller: safety,
                        decoration: const InputDecoration(
                            labelText: 'Safety Score (0-100)'),
                        keyboardType: TextInputType.number),
                    if (existing != null)
                      DropdownButtonFormField<String>(
                        value: status,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: ['on_duty', 'off_duty', 'on_trip', 'suspended']
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) => setModal(() => status = v!),
                      ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () async {
                        if (name.text.isEmpty ||
                            licenseNum.text.isEmpty ||
                            categoryId == null ||
                            expiry.text.isEmpty) {
                          ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                              content: Text('Fill required fields')));
                          return;
                        }
                        try {
                          if (existing == null) {
                            await ApiService.post(ApiConfig.drivers, {
                              'full_name': name.text,
                              'email': email.text.isEmpty ? null : email.text,
                              'phone': phone.text.isEmpty ? null : phone.text,
                              'license_number': licenseNum.text,
                              'license_category_id': categoryId,
                              'license_expiry': expiry.text,
                              'safety_score':
                                  double.tryParse(safety.text) ?? 100,
                            });
                          } else {
                            await ApiService.patch(
                                '${ApiConfig.drivers}/${existing.id}', {
                              'full_name': name.text,
                              'email': email.text.isEmpty ? null : email.text,
                              'phone': phone.text.isEmpty ? null : phone.text,
                              'license_number': licenseNum.text,
                              'license_category_id': categoryId,
                              'license_expiry': expiry.text,
                              'safety_score': double.tryParse(safety.text),
                              'status': status,
                            });
                          }
                          if (mounted) {
                            Navigator.pop(ctx);
                            _load();
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Saved')));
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
    if (_loading && _list.isEmpty)
      return const LoadingState(message: 'Loading drivers…');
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
                Text('Drivers',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const Spacer(),
                if (role == 'manager' || role == "safety_officer")
                  FilledButton.icon(
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('Add Driver'),
                    onPressed: () => _showForm(),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _list.isEmpty
                ? const EmptyState(
                    icon: Icons.person_rounded,
                    title: 'No drivers yet',
                    subtitle: 'Add drivers to assign them to trips.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(AppTheme.spacingMd),
                    itemCount: _list.length,
                    itemBuilder: (_, i) {
                      final d = _list[i];
                      final expiryValid = d.licenseValid ??
                          (DateTime.tryParse(d.licenseExpiry)
                                  ?.isAfter(DateTime.now()) ??
                              false);
                      return Card(
                        margin:
                            const EdgeInsets.only(bottom: AppTheme.spacingSm),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceVariant,
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusSm),
                            ),
                            child: Icon(Icons.person_rounded,
                                color: AppTheme.primary, size: 22),
                          ),
                          title: Text(d.fullName,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 15)),
                          subtitle: Text(
                            '${d.licenseCategoryName ?? '-'} · Expiry: ${d.licenseExpiry} · Safety: ${d.safetyScore.toStringAsFixed(0)}',
                            style: Theme.of(context).textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!expiryValid)
                                StatusPill(status: 'expired', compact: true),
                              StatusPill(status: d.status, compact: true),
                              if (role == 'manager' || role == "safety_officer")
                                IconButton(
                                    icon: const Icon(Icons.edit_rounded,
                                        size: 22),
                                    onPressed: () => _showForm(d)),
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
