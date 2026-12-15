import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../service/service_locator.dart';
import '../../service/settings_service.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/external_media_setup.dart';
import '../maps/maps_screen.dart';

const appVersion = '1.0.0';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = ServiceLocator().settings;
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          children: [
            const _Header('Painel'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Layout da tela inicial', style: TextStyle(fontSize: 18)),
                  const SizedBox(height: 8),
                  SegmentedButton<DashboardLayout>(
                    segments: const [
                      ButtonSegment(
                        value: DashboardLayout.classic,
                        icon: Icon(Icons.dashboard),
                        label: Text('Completo'),
                      ),
                      ButtonSegment(
                        value: DashboardLayout.map,
                        icon: Icon(Icons.map),
                        label: Text('Mapa'),
                      ),
                    ],
                    selected: {s.dashboardLayout},
                    onSelectionChanged: (v) => s.setDashboardLayout(v.first),
                  ),
                ],
              ),
            ),
            SwitchListTile(
              title: const Text('Relógio 24 horas'),
              value: s.use24h,
              onChanged: s.setUse24h,
            ),
            SwitchListTile(
              title: const Text('Manter a tela ligada'),
              subtitle: const Text('Impede que a multimídia apague a tela'),
              value: s.keepScreenOn,
              onChanged: s.setKeepScreenOn,
            ),
            _EditTile(title: 'Cidade exibida', value: s.city, onEdit: (v) => s.setCity(v)),
            const _Header('Navegação'),
            ListTile(
              title: const Text('Aplicativo de mapas'),
              trailing: DropdownButton<NavApp>(
                value: s.navApp,
                style: const TextStyle(fontSize: 20, color: Colors.white),
                underline: const SizedBox.shrink(),
                items: [
                  for (final a in NavApp.values)
                    DropdownMenuItem(value: a, child: Text(navAppName(a))),
                ],
                onChanged: (v) => v == null ? null : s.setNavApp(v),
              ),
            ),
            _EditTile(title: 'Endereço de casa', value: s.homeAddress, onEdit: s.setHomeAddress),
            _EditTile(
              title: 'Endereço do trabalho',
              value: s.workAddress,
              onEdit: s.setWorkAddress,
            ),
            const _Header('Música'),
            const ExternalMediaTile(),
            const _Header('Carro'),
            ListTile(
              title: const Text('Adaptador OBD-II'),
              subtitle: const Text('Rotação, temperatura e bateria via Bluetooth'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pushNamed(context, '/obd'),
            ),
            const _Header('Sobre'),
            const ListTile(
              title: Text('Gol'),
              subtitle: Text('Versão $appVersion · sistema para a multimídia do Gol G5'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String text;

  const _Header(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
    child: Text(
      text.toUpperCase(),
      style: const TextStyle(fontSize: 15, letterSpacing: 1.2, color: G5Theme.accent),
    ),
  );
}

class _EditTile extends StatelessWidget {
  final String title;
  final String value;
  final Future<void> Function(String) onEdit;

  const _EditTile({required this.title, required this.value, required this.onEdit});

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(title),
    subtitle: Text(value.isEmpty ? 'Não definido' : value),
    trailing: const Icon(Icons.edit),
    onTap: () async {
      final v = await askText(context, title: title, initial: value);
      if (v != null) await onEdit(v);
    },
  );
}
