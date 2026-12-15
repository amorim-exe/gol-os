import 'package:material_ui/material_ui.dart';

import 'dock.dart';
import 'drive_panels.dart';
import 'map_panel.dart';
import 'vehicle_panel.dart';

/// The dashboard: driving data on the left, the car in the middle, the map
/// on the right and a dock with media and shortcuts at the bottom.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Padding(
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
        ),
      ),
    );
  }
}
