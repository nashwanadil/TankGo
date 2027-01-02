import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../data.dart';

String fmtNum(double v, String lang, [int d = 3]) {
  if (lang == 'ku') lang = 'ar';
  try {
    return NumberFormat.decimalPatternDigits(locale: lang, decimalDigits: d).format(v);
  } catch (_) {
    return v.toStringAsFixed(d);
  }
}

String fmtDate(DateTime d, String lang) {
  if (lang == 'ku') lang = 'ar';
  try {
    return DateFormat.yMMMd(lang).format(d);
  } catch (_) {
    return d.toIso8601String().substring(0, 10);
  }
}

/// Wrapped in a left-to-right isolate so prices read correctly inside RTL text.
String fmtMoney(double v, String cur, String lang, [int d = 3]) => '\u2066${moneyRaw(v, cur, lang, d)}\u2069';

String moneyRaw(double v, String cur, String lang, [int d = 3]) {
  final n = fmtNum(v, lang, d);
  return cur == 'USD' ? '\$$n' : '$n\u00A0€';
}

String fmtShortDate(DateTime d, String lang) {
  if (lang == 'ku') lang = 'ar';
  try {
    return DateFormat.MMMd(lang).format(d);
  } catch (_) {
    return d.toIso8601String().substring(5, 10);
  }
}

/// "50 L = 76,35 €" for a whole tank at [perLitre].
String fmtTank(double liters, double perLitre, String cur, String lang) =>
    '\u2066${fmtNum(liters, lang, liters % 1 == 0 ? 0 : 1)} L = ${moneyRaw(liters * perLitre, cur, lang, 2)}\u2069';

/// Number as text for an input field: decimal comma where the language uses one, no thousands separators.
String inputText(double v, int d, String lang) {
  final s = v.toStringAsFixed(d);
  return fmtNum(1.5, lang, 1).contains(',') ? s.replaceFirst('.', ',') : s;
}

/// Grid and label step for a price chart: about four round steps (1, 2 or 5 · 10ⁿ), never below one cent.
double niceStep(double range) {
  final raw = math.max(range / 4, 0.01);
  final mag = math.pow(10, (math.log(raw) / math.ln10 + 1e-9).floor()).toDouble();
  final f = raw / mag;
  return mag * (f <= 1.5 ? 1 : f <= 3.5 ? 2 : f <= 7.5 ? 5 : 10);
}

/// [p] plus the height of the phone's navigation bar, which is drawn over the page.
EdgeInsets padNav(BuildContext c, EdgeInsets p) => p.copyWith(bottom: p.bottom + MediaQuery.viewPaddingOf(c).bottom);

String unitLabel(Entry e) => e.unit == 'gal' ? '/gal' : '/L';
