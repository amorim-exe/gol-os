/// Formatting helpers shared by the screens.
String twoDigits(int n) => n.toString().padLeft(2, '0');

String formatClock(DateTime t, {required bool use24h}) {
  if (use24h) return '${twoDigits(t.hour)}:${twoDigits(t.minute)}';
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${twoDigits(t.minute)} ${t.hour < 12 ? 'AM' : 'PM'}';
}

const _weekdays = [
  'Segunda-feira',
  'Terça-feira',
  'Quarta-feira',
  'Quinta-feira',
  'Sexta-feira',
  'Sábado',
  'Domingo',
];

const _months = [
  'janeiro',
  'fevereiro',
  'março',
  'abril',
  'maio',
  'junho',
  'julho',
  'agosto',
  'setembro',
  'outubro',
  'novembro',
  'dezembro',
];

String formatLongDate(DateTime t) =>
    '${_weekdays[t.weekday - 1]}, ${t.day} de ${_months[t.month - 1]}';

String formatDuration(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60);
  return h > 0 ? '$h:${twoDigits(m)}:${twoDigits(s)}' : '$m:${twoDigits(s)}';
}

String formatKm(int km) {
  if (km < 0) return '-${formatKm(-km)}';
  final s = km.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '$buf km';
}

/// 12.43 -> "12,4" (one decimal, Brazilian comma).
String formatDecimal(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

/// 3h 07m, or 7m under an hour.
String formatHm(Duration d) =>
    d.inHours > 0 ? '${d.inHours}h ${twoDigits(d.inMinutes.remainder(60))}m' : '${d.inMinutes}m';

const _shortMonths = [
  'jan',
  'fev',
  'mar',
  'abr',
  'mai',
  'jun',
  'jul',
  'ago',
  'set',
  'out',
  'nov',
  'dez',
];
const _shortWeekdays = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];

/// "Ter, 15 dez"
String formatShortDate(DateTime t) =>
    '${_shortWeekdays[t.weekday - 1]}, ${t.day} ${_shortMonths[t.month - 1]}';

/// "dezembro"
String monthName(DateTime t) => _months[t.month - 1];

/// "Terça-feira"
String weekdayName(DateTime t) => _weekdays[t.weekday - 1];
