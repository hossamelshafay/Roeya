Map<String, dynamic> jsonObject(Object? value) {
  if (value is! Map<String, dynamic>) {
    throw const FormatException('Expected JSON object.');
  }
  return value;
}

List<dynamic> jsonArray(Object? value) {
  if (value is! List<dynamic>) {
    throw const FormatException('Expected JSON array.');
  }
  return value;
}

String requiredText(Object? value) {
  if (value is! String || value.trim().isEmpty) {
    throw const FormatException('Expected text.');
  }
  return value;
}

double nonnegativeNumber(Object? value) {
  if (value is! num || !value.isFinite || value < 0) {
    throw const FormatException('Expected a nonnegative number.');
  }
  return value.toDouble();
}
