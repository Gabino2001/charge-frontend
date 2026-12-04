/// Aides de décodage tolérantes (le serveur peut renvoyer int ou double, null, etc.).
int? asInt(dynamic v) => v is num ? v.toInt() : (v is String ? int.tryParse(v) : null);

double? asDouble(dynamic v) => v is num ? v.toDouble() : (v is String ? double.tryParse(v) : null);

String? asString(dynamic v) {
  if (v == null) return null;
  final String s = v.toString();
  return s.isEmpty ? null : s;
}

bool asBool(dynamic v) => v == true;

DateTime? asDateTime(dynamic v) => v is String ? DateTime.tryParse(v) : null;

List<Map<String, dynamic>> asList(dynamic v) {
  if (v is List) {
    return v.whereType<Map>().map((Map e) => e.cast<String, dynamic>()).toList();
  }
  return <Map<String, dynamic>>[];
}
