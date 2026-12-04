import 'package:intl/intl.dart';

/// Formatage des dates, durées et poids (en français).
class Fmt {
  Fmt._();

  static final DateFormat _day = DateFormat('EEEE d MMMM', 'fr_FR');
  static final DateFormat _dayShort = DateFormat('d MMM', 'fr_FR');
  static final DateFormat _dayYear = DateFormat('d MMM yyyy', 'fr_FR');
  static final DateFormat _iso = DateFormat('yyyy-MM-dd');

  static String isoDate(DateTime d) => _iso.format(d);

  static String today() => _iso.format(DateTime.now());

  static DateTime? parseDate(String? iso) {
    if (iso == null || iso.length < 10) return null;
    return DateTime.tryParse(iso.substring(0, 10));
  }

  /// « lundi 3 décembre » (première lettre en majuscule).
  static String dayLong(DateTime d) {
    final String s = _day.format(d);
    return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
  }

  static String dayShort(String? iso) {
    final DateTime? d = parseDate(iso);
    return d == null ? '—' : _dayShort.format(d);
  }

  static String dayYear(String? iso) {
    final DateTime? d = parseDate(iso);
    return d == null ? '—' : _dayYear.format(d);
  }

  static String dayYearFrom(DateTime? d) => d == null ? '—' : _dayYear.format(d.toLocal());

  /// 90 → « 1:30 », 45 → « 0:45 ».
  static String clock(int seconds) {
    final int s = seconds < 0 ? 0 : seconds;
    final int m = s ~/ 60;
    final int r = s % 60;
    return '$m:${r.toString().padLeft(2, '0')}';
  }

  /// 90 → « 1 min 30 », 45 → « 45 s », 120 → « 2 min ».
  static String restLabel(int seconds) {
    if (seconds < 60) return '$seconds s';
    final int m = seconds ~/ 60;
    final int r = seconds % 60;
    return r == 0 ? '$m min' : '$m min ${r.toString().padLeft(2, '0')}';
  }

  /// 80.0 → « 80 », 82.5 → « 82,5 ».
  static String kg(double? v) {
    if (v == null) return '—';
    final String s = v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
    return s.replaceAll('.', ',');
  }

  static String ratio(double? v) => v == null ? '—' : v.toStringAsFixed(1).replaceAll('.', ',');

  static String greeting() {
    final int h = DateTime.now().hour;
    if (h < 6) return 'Bonne nuit';
    if (h < 18) return 'Bonjour';
    return 'Bonsoir';
  }

  static String firstName(String? fullName) {
    if (fullName == null || fullName.trim().isEmpty) return '';
    return fullName.trim().split(RegExp(r'\s+')).first;
  }
}
