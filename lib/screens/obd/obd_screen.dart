import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../obd/elm327.dart';
import '../../obd/obd_transport.dart';
import '../../service/obd_service.dart';
import '../../service/service_locator.dart';
import '../../widgets/panel.dart';

(Color, String) obdIndicator(ObdState s) => switch (s) {
  ObdState.connected => (G5Theme.ok, 'Conectado'),
  ObdState.connecting => (G5Theme.warn, 'Conectando…'),
  ObdState.noEcu => (G5Theme.warn, 'Aguardando a ignição'),
  ObdState.disconnected => (G5Theme.danger, 'Desconectado'),
  ObdState.unavailable => (G5Theme.textMuted, 'Indisponível'),
};

/// Pairing, connection and live readings of the OBD-II adapter.
class ObdScreen extends StatefulWidget {
  const ObdScreen({super.key});

  @override
  State<ObdScreen> createState() => _ObdScreenState();
}

class _ObdScreenState extends State<ObdScreen> {
  final _obd = ServiceLocator().obd;
  bool? _available;
  List<BtDevice>? _devices;
  String? _listError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final available = await _obd.isAvailable();
    List<BtDevice>? devices;
    String? error;
    if (available) {
      try {
        devices = await _obd.pairedDevices();
      } on ObdException catch (e) {
        error = e.message;
      } catch (_) {
        error = 'Não foi possível listar os aparelhos pareados.';
      }
    }
    if (!mounted) return;
    setState(() {
      _available = available;
      _devices = devices;
      _listError = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('OBD-II')),
      body: ListenableBuilder(
        listenable: _obd,
        builder: (context, _) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 5, child: _connectionPanel()),
              const SizedBox(width: 16),
              Expanded(flex: 6, child: _LiveData(obd: _obd)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _connectionPanel() {
    final (color, label) = obdIndicator(_obd.state);
    final active = _obd.state != ObdState.disconnected && _obd.state != ObdState.unavailable;
    return Panel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.bluetooth, color: color, size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: color),
                ),
              ),
            ],
          ),
          if (_obd.savedName != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${_obd.savedName}${_obd.adapterVersion == null ? '' : ' · ${_obd.adapterVersion}'}',
                style: const TextStyle(fontSize: 15, color: G5Theme.textMuted),
              ),
            ),
          if (_obd.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_obd.error!, style: const TextStyle(fontSize: 15, color: G5Theme.warn)),
            ),
          const SizedBox(height: 12),
          if (_available == false)
            const Text(
              'A leitura OBD-II por Bluetooth funciona na central Android. '
              'Neste aparelho ela não está disponível.',
              style: TextStyle(fontSize: 16, color: G5Theme.textMuted),
            )
          else if (active)
            FilledButton.tonalIcon(
              onPressed: () => _obd.disconnect(),
              icon: const Icon(Icons.link_off),
              label: const Text('Desconectar'),
            )
          else
            Expanded(child: _deviceList()),
        ],
      ),
    );
  }

  Widget _deviceList() {
    if (_available == null) return const Center(child: CircularProgressIndicator());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Escolha o adaptador pareado:',
          style: TextStyle(fontSize: 15, color: G5Theme.textMuted),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: _listError != null
              ? Text(_listError!, style: const TextStyle(fontSize: 16, color: G5Theme.warn))
              : (_devices ?? const []).isEmpty
              ? const Text(
                  'Nenhum aparelho pareado. Ligue o adaptador no carro e pareie em '
                  '"Bluetooth" (senha geralmente 1234 ou 0000).',
                  style: TextStyle(fontSize: 16, color: G5Theme.textMuted),
                )
              : ListView(
                  children: [
                    for (final d in _devices!)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                        leading: Icon(
                          d.looksLikeObd ? Icons.directions_car : Icons.bluetooth,
                          color: d.looksLikeObd ? G5Theme.accent : G5Theme.textMuted,
                        ),
                        title: Text(d.name),
                        subtitle: Text(d.address),
                        onTap: () => _obd.connect(d),
                      ),
                  ],
                ),
        ),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  await _obd.openBluetoothSettings();
                },
                icon: const Icon(Icons.settings_bluetooth),
                label: const Text('Parear'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Atualizar'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LiveData extends StatelessWidget {
  final ObdService obd;

  const _LiveData({required this.obd});

  String _v(double? v, String unit, {bool decimal = false}) =>
      v == null ? '—' : '${decimal ? formatDecimal(v) : v.round()} $unit';

  @override
  Widget build(BuildContext context) {
    final d = obd.data;
    final rows = [
      ('Rotação', _v(d.rpm, 'rpm')),
      ('Velocidade', _v(d.speedKmh, 'km/h')),
      ('Temperatura do motor', _v(d.coolantC, '°C')),
      ('Bateria', _v(d.batteryV, 'V', decimal: true)),
      ('Carga do motor', _v(d.loadPct, '%')),
      ('Acelerador', _v(d.throttlePct, '%')),
      ('Temperatura do ar', _v(d.intakeC, '°C')),
      (
        'Luz de injeção',
        switch (d.checkEngine) {
          null => '—',
          true => 'ACESA · ${d.troubleCodes} código(s)',
          false => 'Apagada',
        },
      ),
    ];
    return Panel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Leitura ao vivo',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              children: [
                for (final (label, value) in rows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            style: const TextStyle(fontSize: 17, color: G5Theme.textMuted),
                          ),
                        ),
                        Text(
                          value,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                            color: value.startsWith('ACESA') ? G5Theme.danger : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                const Divider(height: 28),
                const Text(
                  'Somente leitura: o G5 OS bloqueia qualquer comando que altere o carro, '
                  'como apagar códigos de erro.\n'
                  'Se o carro for ficar parado por dias, tire o adaptador da tomada OBD: '
                  'ele continua ligado e pode descarregar a bateria.\n'
                  'Deixe o adaptador longe dos pedais e do joelho.',
                  style: TextStyle(fontSize: 14, color: G5Theme.textMuted, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
