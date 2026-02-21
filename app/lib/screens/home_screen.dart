import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/auth_provider.dart';
import 'dashboard_screen.dart';
import 'vehicles_screen.dart';
import 'trips_screen.dart';
import 'maintenance_screen.dart';
import 'fuel_expense_screen.dart';
import 'drivers_screen.dart';
import 'analytics_screen.dart';
import '../models/user_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  List<(String, IconData, Widget)> _buildTabs(UserModel? user) {
    final tabs = <(String, IconData, Widget)>[
      ('Command Center', Icons.dashboard_rounded, const DashboardScreen()),
      ('Vehicles', Icons.directions_car_rounded, const VehiclesScreen()),
      ('Trips', Icons.route_rounded, const TripsScreen()),
      //('Maintenance', Icons.build_rounded, const MaintenanceScreen()),
      (
        'Fuel & Expenses',
        Icons.local_gas_station_rounded,
        const FuelExpenseScreen()
      ),
      ('Drivers', Icons.person_rounded, const DriversScreen()),
    ];

    // Show Analytics only if NOT dispatcher
    // Hide Analytics if role == 'dispatcher'
    if (user?.role != 'dispatcher') {
      tabs.add(('Analytics', Icons.analytics_rounded, const AnalyticsScreen()));
      tabs.add(('Maintenance', Icons.build_rounded, const MaintenanceScreen()));
    }

    return tabs;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final tabs = _buildTabs(auth.user);
    // Prevent index overflow if tab removed
    if (_index >= tabs.length) {
      _index = tabs.length - 1;
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(tabs[_index].$1),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.person_rounded,
                        size: 18, color: Colors.white),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${auth.user?.fullName ?? ''} · ${auth.user?.role ?? ''}',
                        style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                            fontWeight: FontWeight.w500),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async => await auth.logout(),
          ),
        ],
      ),
      body: tabs[_index].$3,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: tabs
              .map(
                (t) => NavigationDestination(
                  icon: Icon(t.$2, size: 24),
                  label: t.$1,
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}
