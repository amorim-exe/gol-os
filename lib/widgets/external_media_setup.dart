import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../service/external_media_service.dart';
import '../service/service_locator.dart';

/// Explains and opens the Android setting that lets Gol see the phone's
/// music over Bluetooth (and other apps' music).
Future<void> showExternalMediaSetup(BuildContext context) {
  final media = ServiceLocator().externalMedia;
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Música do celular'),
      content: const SizedBox(
        width: 480,
        child: Text(
          'Para mostrar e controlar a música do celular conectado por Bluetooth '
          '(e de apps como Spotify), o Android pede que o Gol tenha "acesso a notificações".\n\n'
          'Na próxima tela, ative o Gol. Ele só lê o que está tocando; '
          'o conteúdo das suas notificações não é lido nem guardado.',
          style: TextStyle(fontSize: 17, height: 1.4),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Agora não')),
        FilledButton(
          onPressed: () {
            Navigator.pop(ctx);
            media.openAccessSettings();
          },
          child: const Text('Abrir configurações'),
        ),
      ],
    ),
  );
}

/// Settings row with the current state of that permission.
class ExternalMediaTile extends StatelessWidget {
  const ExternalMediaTile({super.key});

  @override
  Widget build(BuildContext context) {
    final media = ServiceLocator().externalMedia;
    return ListenableBuilder(
      listenable: media,
      builder: (context, _) {
        final (subtitle, color) = switch (media.access) {
          ExternalMediaAccess.granted => (
            'Ativado: a música do celular aparece no painel',
            G5Theme.ok,
          ),
          ExternalMediaAccess.denied => ('Toque para permitir', G5Theme.warn),
          ExternalMediaAccess.unknown => ('Verificando…', G5Theme.textMuted),
          ExternalMediaAccess.unsupported => ('Disponível na central Android', G5Theme.textMuted),
        };
        return ListTile(
          title: const Text('Música do celular (Bluetooth) e outros apps'),
          subtitle: Text(subtitle, style: TextStyle(color: color)),
          trailing: const Icon(Icons.bluetooth_audio),
          onTap: media.access == ExternalMediaAccess.unsupported
              ? null
              : () => showExternalMediaSetup(context),
        );
      },
    );
  }
}
