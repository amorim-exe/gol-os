import 'package:material_ui/material_ui.dart';

import '../../service/service_locator.dart';
import '../../service/settings_service.dart';
import 'dock.dart';
import 'drive_panels.dart';
import 'map_dashboard.dart';
import 'map_panel.dart';
import 'vehicle_panel.dart';

/// Home: the layout chosen in Settings.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = ServiceLocator().settings;
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) => switch (settings.dashboardLayout) {
            DashboardLayout.classic => const ClassicDashboard(),
            DashboardLayout.map => const MapDashboard(),
          },
        ),
      ),
    );
  }
}

/// Three columns: gauges and trip, clock and car, map; dock below.
class ClassicDashboard extends StatelessWidget {
  const ClassicDashboard({super.key});

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(_gap),
      child: Column(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 26,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 5, child: GaugesPanel()),
                      SizedBox(height: _gap),
                      Expanded(flex: 4, child: TripPanel()),
                    ],
                  ),
                ),
                SizedBox(width: _gap),
                Expanded(flex: 42, child: VehiclePanel()),
                SizedBox(width: _gap),
                Expanded(flex: 32, child: MapPanel()),
              ],
            ),
          ),
          SizedBox(height: _gap),
          Dock(),
        ],
      ),
    );
  }
}
