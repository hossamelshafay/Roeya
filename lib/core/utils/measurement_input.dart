abstract final class MeasurementInput {
  static String normalize(String value) => String.fromCharCodes(
    value.trim().runes.map(
      (rune) => switch (rune) {
        >= 0x660 && <= 0x669 => rune - 0x660 + 48,
        >= 0x6F0 && <= 0x6F9 => rune - 0x6F0 + 48,
        0x66B || 0x2C => 0x2E,
        _ => rune,
      },
    ),
  );

  static double? positive(String value) {
    final normalized = normalize(value);
    final number = double.tryParse(normalized);
    return number == null || !number.isFinite || number <= 0 ? null : number;
  }
}
