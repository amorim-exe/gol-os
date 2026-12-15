import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/theme.dart';

/// Song progress you can drag to move forward or back. While dragging, the
/// thumb follows the finger and the song jumps when it is released.
class SeekBar extends StatefulWidget {
  final Duration position;
  final Duration? total;
  final Future<void> Function(Duration to) onSeek;

  const SeekBar({super.key, required this.position, required this.total, required this.onSeek});

  @override
  State<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<SeekBar> {
  double? _dragging;

  @override
  Widget build(BuildContext context) {
    final totalMs = (widget.total ?? Duration.zero).inMilliseconds.toDouble();
    final canSeek = totalMs > 0;
    final value = _dragging ?? widget.position.inMilliseconds.toDouble().clamp(0.0, totalMs);
    const style = TextStyle(fontSize: 12, color: G5Theme.textMuted);
    return Row(
      children: [
        SizedBox(
          width: 40,
          child: Text(formatDuration(Duration(milliseconds: value.round())), style: style),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              activeTrackColor: G5Theme.accent,
              inactiveTrackColor: Colors.white.withValues(alpha: 0.1),
              thumbColor: Colors.white,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
              padding: EdgeInsets.zero,
            ),
            child: Slider(
              value: canSeek ? value : 0,
              max: canSeek ? totalMs : 1,
              onChanged: canSeek ? (v) => setState(() => _dragging = v) : null,
              onChangeEnd: canSeek
                  ? (v) async {
                      await widget.onSeek(Duration(milliseconds: v.round()));
                      if (mounted) setState(() => _dragging = null);
                    }
                  : null,
            ),
          ),
        ),
        SizedBox(
          width: 40,
          child: Text(
            formatDuration(widget.total ?? Duration.zero),
            textAlign: TextAlign.right,
            style: style,
          ),
        ),
      ],
    );
  }
}
