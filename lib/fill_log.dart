import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data.dart';

/// One fill-up. Amounts are in the currency of the country file (EUR, or USD for the United States).
class Fill {
  final String id, cc, fuel, place;
  final DateTime date;
  final double litres, price, total;

  /// Odometer in km; null when the driver did not enter it.
  final double? odo;

  /// Filled up completely / an earlier fill-up was not entered.
  final bool full, missed;

  /// Official average of that country and week per litre, stored once known so the comparison survives offline.
  final double? ref;
  const Fill({required this.id, required this.date, required this.cc, required this.fuel, required this.litres, required this.price, required this.total, this.odo, this.full = true, this.missed = false, this.place = '', this.ref});

  String get currency => cc == 'US' ? 'USD' : 'EUR';

  Fill withRef(double? r) => Fill(id: id, date: date, cc: cc, fuel: fuel, litres: litres, price: price, total: total, odo: odo, full: full, missed: missed, place: place, ref: r);

  Map<String, Object?> toJson() => {
    'id': id, 'd': isoDay(date), 'cc': cc, 'f': fuel, 'l': litres, 'p': price, 't': total, //
    if (odo != null) 'o': odo, if (!full) 'part': true, if (missed) 'miss': true, if (place.isNotEmpty) 's': place, if (ref != null) 'r': ref,
  };

  factory Fill.fromJson(Map j) {
    double n(String k) => (j[k] as num).toDouble();
    return Fill(
      id: j['id'] as String, date: DateTime.parse(j['d'] as String), cc: j['cc'] as String, fuel: j['f'] as String, litres: n('l'), price: n('p'), total: n('t'), //
      odo: (j['o'] as num?)?.toDouble(), full: j['part'] != true, missed: j['miss'] == true, place: j['s'] as String? ?? '', ref: (j['r'] as num?)?.toDouble(),
    );
  }
}

String isoDay(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Distance, fuel and cost between two complete fill-ups.
class Segment {
  final double km, litres, cost;
  const Segment(this.km, this.litres, this.cost);
  double get per100 => litres / km * 100;
}

/// Consumption per closing fill-up (id -> segment). Only the way between two complete fill-ups can be measured;
/// partial fill-ups in between are added. A forgotten fill-up or a missing odometer breaks the chain.
/// Each fuel has its own chain.
Map<String, Segment> segmentsOf(List<Fill> fills) {
  final out = <String, Segment>{};
  final open = <String, ({double odo, double litres, double cost})>{};
  for (final f in sortedFills(fills)) {
    final s = open[f.fuel];
    if (f.missed) open.remove(f.fuel);
    if (s != null && !f.missed) {
      final sum = (odo: s.odo, litres: s.litres + f.litres, cost: s.cost + f.total);
      if (!f.full || f.odo == null) {
        open[f.fuel] = sum;
        if (f.full && f.odo == null) open.remove(f.fuel);
        continue;
      }
      final km = f.odo! - s.odo;
      if (km > 0) out[f.id] = Segment(km, sum.litres, sum.cost);
    }
    if (f.full && f.odo != null) open[f.fuel] = (odo: f.odo!, litres: 0, cost: 0);
  }
  return out;
}

/// Oldest first; on the same day the odometer decides.
List<Fill> sortedFills(List<Fill> fills) => [...fills]..sort((a, b) {
  final d = a.date.compareTo(b.date);
  if (d != 0) return d;
  if (a.odo != null && b.odo != null && a.odo != b.odo) return a.odo!.compareTo(b.odo!);
  return a.id.compareTo(b.id);
});

/// Whether an odometer reading fits between the fill-ups before and after [date]. Only the same fuel counts:
/// a household may keep a petrol and a diesel car in one log.
bool odoFits(List<Fill> fills, {required String? id, required DateTime date, required String fuel, required double odo}) => fills.every(
  (f) => f.id == id || f.fuel != fuel || f.odo == null || f.date == date || (f.date.isBefore(date) ? f.odo! < odo : f.odo! > odo),
);

/// Official average per litre that applied on [day]: the last published price, at most one week old and with no
/// fuel tax change since. Null when there is nothing fair to compare with.
double? officialOn(Series? s, DateTime day, {List<DateTime> steps = const []}) {
  if (s == null) return null;
  (DateTime, double)? last;
  for (final p in s.points) {
    if (dayDiff(p.$1, day) < 0) break;
    last = p;
  }
  if (last == null || dayDiff(last.$1, day) > 7) return null;
  if (steps.any((x) => dayDiff(last!.$1, x) > 0 && dayDiff(x, day) >= 0)) return null;
  return s.unit == 'gal' ? last.$2 / galToL : last.$2;
}

/// The driver's fill-ups, kept only on the device.
class FillLog extends ChangeNotifier {
  FillLog(this._p) {
    _read();
  }
  final SharedPreferences _p;
  static const _key = 'fillLog';
  List<Fill> _fills = [];

  /// Newest first.
  List<Fill> get fills => _fills;

  void _read() {
    final raw = _p.getString(_key);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map;
      _set([for (final f in j['fills'] as List) Fill.fromJson(f as Map)]);
    } catch (_) {
      // Unreadable: keep the raw text aside instead of overwriting it with the next fill-up.
      _p.setString('${_key}_broken', raw);
    }
  }

  void _set(List<Fill> v) => _fills = sortedFills(v).reversed.toList();

  Future<void> _save() async {
    notifyListeners();
    await _p.setString(_key, jsonEncode({'v': 1, 'fills': [for (final f in _fills) f.toJson()]}));
  }

  /// Adds [f] or replaces the fill-up with the same id.
  Future<void> put(Fill f) {
    _set([..._fills.where((x) => x.id != f.id), f]);
    return _save();
  }

  Future<void> remove(String id) {
    _set([..._fills.where((x) => x.id != id)]);
    return _save();
  }

  /// Measured consumption in L/100 km over the last 10 measured distances, or null.
  double? average([String? fuel]) {
    final seg = segmentsOf(_fills);
    final use = [for (final f in _fills) if (fuel == null || f.fuel == fuel) ?seg[f.id]].take(10).toList();
    if (use.isEmpty) return null;
    return use.fold(0.0, (a, s) => a + s.litres) / use.fold(0.0, (a, s) => a + s.km) * 100;
  }

  /// Fills in missing official averages. Countries without a published price for that week stay open.
  Future<void> resolveRefs(Api api) async {
    final hist = <String, Map<String, Series>>{};
    final found = <String, double>{};
    for (final f in [..._fills]) {
      if (f.ref != null) continue;
      final h = hist[f.cc] ??= await api.historyAll(f.cc);
      final r = officialOn(h[f.fuel], f.date, steps: taxStepsFor(f.cc, f.fuel));
      if (r != null) found[f.id] = r;
    }
    if (found.isEmpty) return;
    _fills = [for (final f in _fills) f.ref == null && found[f.id] != null ? f.withRef(found[f.id]) : f];
    await _save();
  }

  // ---- CSV: the driver's own copy, e.g. for a new phone or a spreadsheet.

  static const _head = ['date', 'country', 'fuel', 'odometer_km', 'litres', 'price_per_litre', 'total', 'full_tank', 'missed_before', 'station'];

  String toCsv() {
    // Text starting with = + - @ would run as a formula in a spreadsheet.
    String q(String s) => '"${(RegExp(r'^[=+\-@]').hasMatch(s) ? "'$s" : s).replaceAll('"', '""').replaceAll(RegExp(r'[\r\n]+'), ' ')}"';
    return [
      _head.join(','),
      for (final f in _fills.reversed) [isoDay(f.date), f.cc, f.fuel, f.odo ?? '', f.litres, f.price, f.total, f.full ? 1 : 0, f.missed ? 1 : 0, q(f.place)].join(','),
      '',
    ].join('\r\n');
  }

  /// Adds the fill-ups of an exported file and returns how many were new; null when it is not such a file.
  Future<int?> addCsv(String text) async {
    final rows = _csvRows(text.replaceFirst('\uFEFF', ''));
    if (rows.isEmpty || rows.first.length < _head.length || rows.first.first != _head.first) return null;
    String k(Fill f) => '${isoDay(f.date)}|${f.cc}|${f.fuel}|${f.litres}|${f.total}|${f.odo}';
    final have = {for (final f in _fills) k(f)};
    final add = <Fill>[];
    final base = DateTime.now().microsecondsSinceEpoch;
    for (final (i, r) in rows.skip(1).indexed) {
      if (r.length < _head.length) continue;
      final d = DateTime.tryParse(r[0]);
      final l = double.tryParse(r[4]), p = double.tryParse(r[5]), t = double.tryParse(r[6]);
      if (d == null || l == null || p == null || t == null || l <= 0 || p <= 0 || !const {'e95', 'diesel', 'lpg'}.contains(r[2]) || !RegExp(r'^[A-Z]{2}$').hasMatch(r[1])) continue;
      final f = Fill(id: '${base + i}', date: DateTime(d.year, d.month, d.day), cc: r[1], fuel: r[2], odo: double.tryParse(r[3]), litres: l, price: p, total: t, full: r[7] == '1', missed: r[8] == '1', place: r[9].replaceFirst(RegExp(r"^'(?=[=+\-@])"), ''));
      if (have.add(k(f))) add.add(f);
    }
    if (add.isNotEmpty) {
      _set([..._fills, ...add]);
      await _save();
    }
    return add.length;
  }
}

List<List<String>> _csvRows(String s) {
  final rows = <List<String>>[];
  for (final line in const LineSplitter().convert(s)) {
    if (line.trim().isEmpty) continue;
    final cells = <String>[];
    final b = StringBuffer();
    var quoted = false;
    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (quoted && ch == '"' && i + 1 < line.length && line[i + 1] == '"') {
        b.write('"');
        i++;
      } else if (ch == '"') {
        quoted = !quoted;
      } else if (ch == ',' && !quoted) {
        cells.add(b.toString());
        b.clear();
      } else {
        b.write(ch);
      }
    }
    cells.add(b.toString());
    rows.add(cells);
  }
  return rows;
}
