/// Safe, strongly-typed readers for decoded JSON maps.
String readString(Map<String, Object?> map, String key, {String fallback = ''}) {
  final value = map[key];
  return value is String ? value : fallback;
}

int readInt(Map<String, Object?> map, String key, {int fallback = 0}) {
  final value = map[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
  return fallback;
}

double readDouble(Map<String, Object?> map, String key, {double fallback = 0}) {
  final value = map[key];
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return fallback;
}

bool readBool(Map<String, Object?> map, String key, {bool fallback = false}) {
  final value = map[key];
  return value is bool ? value : fallback;
}

DateTime readDateTime(
  Map<String, Object?> map,
  String key, {
  DateTime? fallback,
}) {
  final value = map[key];
  if (value is String) {
    return DateTime.tryParse(value) ?? fallback ?? DateTime.fromMillisecondsSinceEpoch(0);
  }
  return fallback ?? DateTime.fromMillisecondsSinceEpoch(0);
}

Map<String, Object?> toStringObjectMap(Object? raw) {
  if (raw is Map<String, Object?>) {
    return raw;
  }
  if (raw is Map) {
    return raw.map((key, value) => MapEntry(key.toString(), value));
  }
  return const <String, Object?>{};
}
