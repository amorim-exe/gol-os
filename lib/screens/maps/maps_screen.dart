import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../service/service_locator.dart';
import '../../service/settings_service.dart';
import '../../widgets/dialogs.dart';

String navAppName(NavApp app) => switch (app) {
  NavApp.googleMaps => 'Google Maps',
  NavApp.waze => 'Waze',
};

/// Navigation shortcuts. Routing itself is done by Google Maps or Waze.
class MapsScreen extends StatefulWidget {
  const MapsScreen({super.key});

  @override
  State<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends State<MapsScreen> {
  final _sl = ServiceLocator();
  final _destination = TextEditingController();

  @override
  void dispose() {
    _destination.dispose();
    super.dispose();
  }

  Future<void> _go([String? destination]) async {
    final app = _sl.settings.navApp;
    final ok = await _sl.navigation.open(app, destination: destination);
    if (!ok && mounted) {
      toast(context, 'Não foi possível abrir o ${navAppName(app)}. Ele está instalado?');
    }
  }

  Future<void> _goSaved(String label, String address, Future<void> Function(String) save) async {
    if (address.isNotEmpty) return _go(address);
    final typed = await askText(context, title: 'Endereço de $label', hint: 'Rua, número, cidade');
    if (typed == null || typed.trim().isEmpty) return;
    await save(typed);
    return _go(typed);
  }

  @override
  Widget build(BuildContext context) {
    final settings = _sl.settings;
    return Scaffold(
      appBar: AppBar(title: const Text('Mapas')),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => Padding(
          padding: const EdgeInsets.fromLTRB(32, 8, 32, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Text(
                    'Navegar com',
                    style: TextStyle(fontSize: 20, color: G5Theme.textMuted),
                  ),
                  const SizedBox(width: 16),
                  SegmentedButton<NavApp>(
                    segments: [
                      for (final a in NavApp.values)
                        ButtonSegment(
                          value: a,
                          label: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Text(navAppName(a), style: const TextStyle(fontSize: 18)),
                          ),
                        ),
                    ],
                    selected: {settings.navApp},
                    onSelectionChanged: (s) => settings.setNavApp(s.first),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _destination,
                      style: const TextStyle(fontSize: 22),
                      textInputAction: TextInputAction.go,
                      decoration: const InputDecoration(
                        hintText: 'Para onde?',
                        prefixIcon: Icon(Icons.search, size: 30),
                        contentPadding: EdgeInsets.symmetric(vertical: 20),
                      ),
                      onSubmitted: (v) => v.trim().isEmpty ? null : _go(v),
                    ),
                  ),
                  const SizedBox(width: 16),
                  FilledButton.icon(
                    onPressed: () =>
                        _destination.text.trim().isEmpty ? null : _go(_destination.text),
                    icon: const Icon(Icons.navigation),
                    label: const Text('Ir'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: _Shortcut(
                        icon: Icons.home,
                        label: 'Casa',
                        detail: settings.homeAddress.isEmpty
                            ? 'Toque para definir'
                            : settings.homeAddress,
                        onTap: () =>
                            _goSaved('casa', settings.homeAddress, settings.setHomeAddress),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _Shortcut(
                        icon: Icons.work,
                        label: 'Trabalho',
                        detail: settings.workAddress.isEmpty
                            ? 'Toque para definir'
                            : settings.workAddress,
                        onTap: () =>
                            _goSaved('trabalho', settings.workAddress, settings.setWorkAddress),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _Shortcut(
                        icon: Icons.map,
                        label: 'Abrir mapa',
                        detail: navAppName(settings.navApp),
                        onTap: _go,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  final IconData icon;
  final String label;
  final String detail;
  final VoidCallback onTap;

  const _Shortcut({
    required this.icon,
    required this.label,
    required this.detail,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: G5Theme.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 48, color: G5Theme.accent),
              const SizedBox(height: 10),
              Text(label, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(
                detail,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16, color: G5Theme.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
