import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../service/service_locator.dart';
import '../../service/trip_service.dart';
import '../../widgets/arc_gauge.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/panel.dart';

/// Speed (GPS) and RPM (OBD-II) dials.
class GaugesPanel extends StatelessWidget {
  const GaugesPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator();
    return Panel(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
      child: ListenableBuilder(
        listenable: Listenable.merge([sl.trip, sl.obd]),
        builder: (context, _) {
          final hasGps = sl.trip.status == GpsStatus.active;
          // The car's own speed sensor wins over the GPS when OBD is connected.
          final speed = sl.obd.data.speedKmh ?? (hasGps ? sl.trip.speedKmh : null);
          return Row(
            children: [
              Expanded(
                child: Center(
                  child: ArcGauge(value: speed, max: 180, unit: 'km/h'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Center(
                  child: ArcGauge(
                    value: sl.obd.data.rpm,
                    max: 7000,
                    unit: 'rpm',
                    colors: const [G5Theme.warn, G5Theme.danger],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Distance, time and speeds of the current trip.
/// The user's photo next to the trip numbers.
class TripPanel extends StatelessWidget {
  const TripPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final trip = ServiceLocator().trip;
    return Panel(
      padding: const EdgeInsets.all(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Expanded(flex: 11, child: PhotoSlot()),
          const SizedBox(width: 10),
          Expanded(
            flex: 9,
            child: ListenableBuilder(
              listenable: trip,
              builder: (context, _) => Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Stat(value: formatDecimal(trip.distanceKm), label: 'Viagem km'),
                  _Stat(value: trip.averageKmh.round().toString(), label: 'Média km/h'),
                  _Stat(value: trip.maxKmh.round().toString(), label: 'Máx km/h'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tap to choose a picture; tap again to change or remove it.
class PhotoSlot extends StatefulWidget {
  const PhotoSlot({super.key});

  @override
  State<PhotoSlot> createState() => _PhotoSlotState();
}

class _PhotoSlotState extends State<PhotoSlot> {
  final _photo = ServiceLocator().photo;
  bool _busy = false;

  Future<void> _pick() async {
    setState(() => _busy = true);
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.image,
        dialogTitle: 'Escolha uma foto',
      );
      if (picked.isEmpty) return;
      final f = picked.first;
      final ok = await _photo.setPhoto(name: f.name, bytes: f.readAsByteStream());
      if (!ok && mounted) toast(context, 'Formato não suportado. Use JPG, PNG ou WEBP.');
    } catch (e) {
      if (mounted) toast(context, 'Não foi possível usar essa imagem.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _options() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Trocar foto'),
              onTap: () => Navigator.pop(ctx, 'change'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Remover foto'),
              onTap: () => Navigator.pop(ctx, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (choice == 'change') await _pick();
    if (choice == 'remove') await _photo.remove();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _photo,
      builder: (context, _) {
        final path = _photo.path;
        return Material(
          color: G5Theme.surfaceHigh,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _busy ? null : (path == null ? _pick : _options),
            child: path != null
                ? Image.file(
                    File(path),
                    key: ValueKey(path),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const _PhotoPlaceholder(),
                  )
                : _busy
                ? const Center(child: CircularProgressIndicator())
                : const _PhotoPlaceholder(),
          ),
        );
      },
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 1.5),
    ),
    child: const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.add_photo_alternate_outlined, size: 40, color: G5Theme.textMuted),
          SizedBox(height: 6),
          Text(
            'Adicionar foto',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: G5Theme.textMuted),
          ),
        ],
      ),
    ),
  );
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;

  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      FittedBox(
        child: Text(
          value,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, height: 1.1),
        ),
      ),
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12, color: G5Theme.textMuted),
      ),
    ],
  );
}
