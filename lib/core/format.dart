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
  final s = km.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '$buf km';
}
