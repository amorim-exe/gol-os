/// Mode 01 PIDs used by G5 OS, with their SAE J1979 formulas.
abstract final class Pid {
  static const supported00 = 0x00;
  static const status = 0x01;
  static const engineLoad = 0x04;
  static const coolantTemp = 0x05;
  static const rpm = 0x0C;
  static const speed = 0x0D;
  static const intakeTemp = 0x0F;
  static const throttle = 0x11;
  static const supported20 = 0x20;

  static int? _a(List<int>? b) => (b == null || b.isEmpty) ? null : b[0];

  static double? rpmOf(List<int>? b) =>
      (b == null || b.length < 2) ? null : (b[0] * 256 + b[1]) / 4;
  static double? speedOf(List<int>? b) => _a(b)?.toDouble();
  static double? tempOf(List<int>? b) => _a(b) == null ? null : _a(b)! - 40.0;
  static double? percentOf(List<int>? b) => _a(b) == null ? null : _a(b)! * 100 / 255;

  /// 0101: bit 7 of A = check engine light, low 7 bits = number of codes.
  static (bool, int)? statusOf(List<int>? b) =>
      _a(b) == null ? null : ((_a(b)! & 0x80) != 0, _a(b)! & 0x7F);

  /// Decodes a "supported PIDs" bitmap (0100, 0120...) into PID numbers.
  static Set<int> supportedOf(int base, List<int>? b) {
    final out = <int>{};
    if (b == null) return out;
    for (var byte = 0; byte < b.length && byte < 4; byte++) {
      for (var bit = 0; bit < 8; bit++) {
        if (b[byte] & (0x80 >> bit) != 0) out.add(base + byte * 8 + bit + 1);
      }
    }
    return out;
  }
}
