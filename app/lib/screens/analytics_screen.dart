// import 'dart:convert';
// import 'package:flutter/material.dart';
// import '../../config/api_config.dart';
// import '../../services/api_service.dart';
// import '../../theme/app_theme.dart';
// import '../../widgets/error_state.dart';
// import '../../widgets/loading_state.dart';

// class AnalyticsScreen extends StatefulWidget {
//   const AnalyticsScreen({super.key});

//   @override
//   State<AnalyticsScreen> createState() => _AnalyticsScreenState();
// }

// class _AnalyticsScreenState extends State<AnalyticsScreen> {
//   List<dynamic> _fuelEfficiency = [];
//   List<dynamic> _vehicleRoi = [];
//   bool _loading = true;
//   String? _error;

//   @override
//   void initState() {
//     super.initState();
//     _load();
//   }

//   Future<void> _load() async {
//     setState(() { _loading = true; _error = null; });
//     try {
//       final results = await Future.wait([
//         ApiService.get(ApiConfig.analyticsFuelEfficiency),
//         ApiService.get(ApiConfig.analyticsVehicleRoi),
//       ]);
//       if (results[0].statusCode == 200) _fuelEfficiency = jsonDecode(results[0].body) as List;
//       if (results[1].statusCode == 200) _vehicleRoi = jsonDecode(results[1].body) as List;
//     } catch (e) {
//       _error = e.toString();
//     }
//     setState(() { _loading = false; });
//   }

//   Future<void> _exportCsv(String type) async {
//     try {
//       final res = await ApiService.get('${ApiConfig.analyticsExportCsv}?type=$type');
//       if (res.statusCode == 200 && mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export $type: ${res.body.length} bytes (in production, save to file)')));
//       }
//     } catch (e) {
//       if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     if (_loading && _fuelEfficiency.isEmpty && _vehicleRoi.isEmpty) return const LoadingState(message: 'Loading analytics…');
//     if (_error != null) return ErrorState(message: _error!, onRetry: _load);
//     return RefreshIndicator(
//       onRefresh: _load,
//       child: SingleChildScrollView(
//         physics: const AlwaysScrollableScrollPhysics(),
//         padding: const EdgeInsets.all(AppTheme.spacingMd),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text('Exports', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
//             const SizedBox(height: 8),
//             Row(
//               children: [
//                 FilledButton.tonal(
//                   onPressed: () => _exportCsv('trips'),
//                   child: const Row(
//                     mainAxisSize: MainAxisSize.min,
//                     children: [
//                       Icon(Icons.download_rounded, size: 20),
//                       SizedBox(width: 8),
//                       Text('CSV Trips'),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(width: 8),
//                 FilledButton.tonal(
//                   onPressed: () => _exportCsv('fuel'),
//                   child: const Row(
//                     mainAxisSize: MainAxisSize.min,
//                     children: [
//                       Icon(Icons.download_rounded, size: 20),
//                       SizedBox(width: 8),
//                       Text('CSV Fuel'),
//                     ],
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: AppTheme.spacingLg),
//             Text('Fuel Efficiency (km/L)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
//             const SizedBox(height: 8),
//             if (_fuelEfficiency.isEmpty)
//               Card(
//                 child: Padding(
//                   padding: const EdgeInsets.all(AppTheme.spacingLg),
//                   child: Row(
//                     children: [
//                       Icon(Icons.local_gas_station_rounded, color: AppTheme.onSurfaceVariant, size: 32),
//                       const SizedBox(width: 12),
//                       Text('No fuel/odometer data yet.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.onSurfaceVariant)),
//                     ],
//                   ),
//                 ),
//               )
//             else
//               Card(
//                 child: ListView.separated(
//                   shrinkWrap: true,
//                   physics: const NeverScrollableScrollPhysics(),
//                   itemCount: _fuelEfficiency.length,
//                   separatorBuilder: (_, __) => const Divider(height: 1),
//                   itemBuilder: (_, i) {
//                     final r = _fuelEfficiency[i] as Map<String, dynamic>;
//                     return ListTile(
//                       title: Text(r['name'] ?? r['license_plate'] ?? 'Vehicle'),
//                       subtitle: Text('Total liters: ${r['total_liters'] ?? 0} • Km range: ${r['km_range'] ?? '-'}'),
//                       trailing: Text(r['km_per_liter'] != null ? '${r['km_per_liter']} km/L' : '-'),
//                     );
//                   },
//                 ),
//               ),
//             const SizedBox(height: 24),
//             Text('Vehicle ROI (Revenue - Cost) / Acquisition', style: Theme.of(context).textTheme.titleMedium),
//             const SizedBox(height: 8),
//             if (_vehicleRoi.isEmpty)
//               Card(
//                 child: Padding(
//                   padding: const EdgeInsets.all(AppTheme.spacingLg),
//                   child: Row(
//                     children: [
//                       Icon(Icons.analytics_rounded, color: AppTheme.onSurfaceVariant, size: 32),
//                       const SizedBox(width: 12),
//                       Expanded(child: Text('No vehicles with acquisition cost.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.onSurfaceVariant))),
//                     ],
//                   ),
//                 ),
//               )
//             else
//               Card(
//                 child: ListView.separated(
//                   shrinkWrap: true,
//                   physics: const NeverScrollableScrollPhysics(),
//                   itemCount: _vehicleRoi.length,
//                   separatorBuilder: (_, __) => const Divider(height: 1),
//                   itemBuilder: (_, i) {
//                     final r = _vehicleRoi[i] as Map<String, dynamic>;
//                     return ListTile(
//                       title: Text(r['name'] ?? r['license_plate'] ?? 'Vehicle'),
//                       subtitle: Text('Acquisition: ${r['acquisition_cost']} • Fuel+Maintenance: ${r['total_operational_cost']}'),
//                       trailing: Text('${r['roi_percent']}%', style: TextStyle(color: (r['roi_percent'] as num?) != null && (r['roi_percent'] as num) < 0 ? Colors.red : null)),
//                     );
//                   },
//                 ),
//               ),
//           ],
//         ),
//       ),
//     );
//   }
// }

//  ============================= new code ===================================

import 'dart:convert';
import 'package:flutter/material.dart';
import '../../config/api_config.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/error_state.dart';
import '../../widgets/loading_state.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:convert';
import 'dart:html' as html;

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  List<dynamic> _fuelEfficiency = [];
  List<dynamic> _vehicleRoi = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        ApiService.get(ApiConfig.analyticsFuelEfficiency),
        ApiService.get(ApiConfig.analyticsVehicleRoi),
      ]);

      if (results[0].statusCode == 200) {
        _fuelEfficiency = jsonDecode(results[0].body) as List;
      }

      if (results[1].statusCode == 200) {
        _vehicleRoi = jsonDecode(results[1].body) as List;
      }
    } catch (e) {
      _error = e.toString();
    }

    setState(() {
      _loading = false;
    });
  }

  Future<void> _exportCsv(String type) async {
    try {
      final res =
          await ApiService.get('${ApiConfig.analyticsExportCsv}?type=$type');

      if (res.statusCode == 200) {
        // Convert response body to bytes
        final bytes = utf8.encode(res.body);

        // Create blob
        final blob = html.Blob([bytes], 'text/csv');

        // Create download url
        final url = html.Url.createObjectUrlFromBlob(blob);

        // Create anchor element
        final anchor = html.AnchorElement(href: url)
          ..setAttribute("download", "$type-report.csv")
          ..click();

        // Clean memory
        html.Url.revokeObjectUrl(url);
      } else {
        throw Exception('Failed to download CSV');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _fuelEfficiency.isEmpty && _vehicleRoi.isEmpty) {
      return const LoadingState(message: 'Loading analytics…');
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
            Text(
              'Exports',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                FilledButton.tonal(
                  onPressed: () => _exportCsv('trips'),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.download_rounded, size: 20),
                      SizedBox(width: 8),
                      Text('CSV Trips'),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: () => _exportCsv('fuel'),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.download_rounded, size: 20),
                      SizedBox(width: 8),
                      Text('CSV Fuel'),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingLg),

            // ------------------ Fuel Efficiency ------------------
            Text(
              'Fuel Efficiency (km/L)',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),

            if (_fuelEfficiency.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.spacingLg),
                  child: Row(
                    children: [
                      Icon(Icons.local_gas_station_rounded,
                          color: AppTheme.onSurfaceVariant, size: 32),
                      const SizedBox(width: 12),
                      Text(
                        'No fuel/odometer data yet.',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: AppTheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              )
            else
              Card(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _fuelEfficiency.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final r = _fuelEfficiency[i] as Map<String, dynamic>;

                    final totalLiters = _toDouble(r['total_liters']);
                    final kmRange = _toDouble(r['km_range']);
                    final kmPerLiter = _toDouble(r['km_per_liter']);

                    return ListTile(
                      title: Text(r['name'] ?? r['license_plate'] ?? 'Vehicle'),
                      subtitle: Text(
                        'Total liters: ${totalLiters ?? 0} • Km range: ${kmRange ?? '-'}',
                      ),
                      trailing: Text(
                        kmPerLiter != null
                            ? '${kmPerLiter.toStringAsFixed(2)} km/L'
                            : '-',
                      ),
                    );
                  },
                ),
              ),

            const SizedBox(height: 24),

            // ------------------ Vehicle ROI ------------------
            Text(
              'Vehicle ROI (Revenue - Cost) / Acquisition',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),

            if (_vehicleRoi.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.spacingLg),
                  child: Row(
                    children: [
                      Icon(Icons.analytics_rounded,
                          color: AppTheme.onSurfaceVariant, size: 32),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'No vehicles with acquisition cost.',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: AppTheme.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              Card(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _vehicleRoi.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final r = _vehicleRoi[i] as Map<String, dynamic>;

                    final roi = _toDouble(r['roi_percent']);
                    final acquisition = _toDouble(r['acquisition_cost']) ?? 0;
                    final operational =
                        _toDouble(r['total_operational_cost']) ?? 0;

                    return ListTile(
                      title: Text(r['name'] ?? r['license_plate'] ?? 'Vehicle'),
                      subtitle: Text(
                        'Acquisition: $acquisition • Fuel+Maintenance: $operational',
                      ),
                      trailing: Text(
                        roi != null ? '${roi.toStringAsFixed(2)}%' : '-',
                        style: TextStyle(
                          color: roi != null && roi < 0 ? Colors.red : null,
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
