import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'stations.dart';

const dataBase = String.fromEnvironment('DATA_BASE', defaultValue: 'https://tankgo.nashwanadil.com');
const galToL = 3.78541;

class Entry {
  final DateTime date;
  final Map<String, double> prices;
  final Map<String, double>? prev;
  final String currency, unit, frequency, source;
  Entry(this.date, this.prices, this.prev, this.currency, this.unit, this.frequency, this.source);

  static Map<String, double> _m(Map v) => {for (final e in v.entries) e.key as String: (e.value as num).toDouble()};

  factory Entry.fromJson(Map j) => Entry(DateTime.parse(j['date']), _m(j['prices']), j['prev'] == null ? null : _m(j['prev']), j['currency'], j['unit'], j['frequency'], j['source']);

  /// Price per litre (converts US gallon prices).
  double perLitre(double v) => unit == 'gal' ? v / galToL : v;
}

class Series {
  final String currency, unit;
  final List<(DateTime, double)> points;
  Series(this.currency, this.unit, this.points);
}

/// Indicative price outlook derived from crude oil (Brent) and EUR/USD.
class Signal {
  final String direction; // up | down | flat
  final double deltaCt; // crude cost change in ct/L over ~2 weeks
  Signal(this.direction, this.deltaCt);
}

/// Estimated price for today: the latest official price carried forward by the average daily
/// change of the last 28 days (random walk with drift). Change is capped at 5 % of the price.
/// Returns null when the history is too short, or when a fuel tax change ([steps]) lies in the period used:
/// a sudden step is neither in the old price nor part of a trend.
double? estimateNow(Entry e, String fuel, Series? hist, DateTime now, {List<DateTime> steps = const []}) {
  final price = e.prices[fuel];
  if (price == null || hist == null) return null;
  final from = e.date.subtract(const Duration(days: 28));
  final pts = [for (final p in hist.points) if (!p.$1.isBefore(from) && !p.$1.isAfter(e.date)) p];
  if (pts.length < 3) return null;
  final span = dayDiff(pts.first.$1, pts.last.$1);
  if (span <= 0) return null;
  if (steps.any((s) => dayDiff(pts.first.$1, s) > 0 && dayDiff(s, now) >= 0)) return null;
  final perDay = (pts.last.$2 - pts.first.$2) / span;
  final age = dayDiff(e.date, now).clamp(0, 14);
  final cap = price * 0.05;
  return price + (perDay * age).clamp(-cap, cap);
}

/// Days on which a country changed its tax on petrol and diesel. `v1/config.json` (`taxSteps`) can add more.
final Map<String, List<DateTime>> taxSteps = {
  'DE': [DateTime(2027, 1, 1)], // end of the temporary fuel tax cut
};

List<DateTime> taxStepsFor(String cc, String fuel) => fuel == 'lpg' ? const [] : taxSteps[cc] ?? const [];

/// Reads `{"DE": ["2027-01-01"]}`; anything else is ignored.
void addTaxSteps(Object? v) {
  if (v is! Map) return;
  for (final e in v.entries) {
    for (final x in e.value is List ? e.value as List : const []) {
      final d = DateTime.tryParse('$x');
      if (d != null) taxSteps['${e.key}'] = [...?taxSteps['${e.key}'], d];
    }
  }
}

/// The tax change that the latest official price does not contain yet, or null.
DateTime? pendingTaxStep(Entry e, String cc, String fuel, DateTime now) =>
    taxStepsFor(cc, fuel).where((s) => dayDiff(e.date, s) > 0 && dayDiff(s, now) >= 0).firstOrNull;

int dayDiff(DateTime a, DateTime b) => DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

class Loaded<T> {
  final T? value;
  final bool offline;
  Loaded(this.value, this.offline);
}

class Api {
  final http.Client client;
  Api([http.Client? c]) : client = c ?? http.Client();

  Future<Loaded<Map<String, dynamic>>> _get(String path, String cacheKey) async {
    SharedPreferences? p;
    try {
      p = await SharedPreferences.getInstance();
    } catch (_) {}
    try {
      final r = await client.get(Uri.parse('$dataBase/$path')).timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
      final body = utf8.decode(r.bodyBytes);
      final j = jsonDecode(body) as Map<String, dynamic>;
      await p?.setString(cacheKey, body);
      return Loaded(j, false);
    } catch (_) {
      final c = p?.getString(cacheKey);
      if (c != null) return Loaded(jsonDecode(c) as Map<String, dynamic>, true);
      return Loaded(null, true);
    }
  }

  /// Remote switches (`v1/config.json`); the value is null when nothing could be read (then nothing changes).
  Future<Loaded<Map<String, dynamic>>> config() => _get('v1/config.json', 'config');

  Future<Loaded<Map<String, Entry>>> latest() async {
    final r = await _get('v1/latest.json', 'latest');
    final c = r.value?['countries'] as Map?;
    if (c == null) return Loaded(null, true);
    return Loaded({for (final e in c.entries) e.key as String: Entry.fromJson(e.value as Map)}, r.offline);
  }

  Future<Signal?> signal() async {
    final j = (await _get('v1/signal.json', 'signal')).value;
    if (j == null || j['direction'] == null) return null;
    return Signal(j['direction'] as String, (j['delta_ct_l'] as num).toDouble());
  }

  /// History per fuel key for one country.
  Future<Map<String, Series>> historyAll(String cc) async {
    final j = (await _get('v1/history/$cc.json', 'hist_$cc')).value;
    if (j == null) return {};
    final out = <String, List<(DateTime, double)>>{};
    for (final e in (j['points'] as Map).entries) {
      final d = DateTime.parse(e.key as String);
      for (final f in (e.value as Map).entries) {
        out.putIfAbsent(f.key as String, () => []).add((d, (f.value as num).toDouble()));
      }
    }
    return {for (final e in out.entries) e.key: Series(j['currency'], j['unit'], e.value..sort((a, b) => a.$1.compareTo(b.$1)))};
  }

  final _stationCache = <String, StationFile>{};

  /// Station list per country (whole file; callers filter on the device). Throws on network/parse errors.
  /// Big files are parsed in an isolate; results are kept in memory only.
  Future<StationFile> stations(String cc, {bool refresh = false}) async {
    if (!refresh && _stationCache[cc] != null) return _stationCache[cc]!;
    final r = await client.get(Uri.parse('$dataBase/v1/stations/$cc.json')).timeout(const Duration(seconds: 60));
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
    final bytes = r.bodyBytes;
    final f = bytes.length > 200000 ? await compute<Uint8List, StationFile>(parseStationFile, bytes) : parseStationFile(bytes);
    return _stationCache[cc] = f;
  }

  /// Country codes that currently have station data, or null if the index cannot be read.
  /// [maxAge] leaves out countries whose file is known to be older (their source has stopped).
  Future<Set<String>?> stationIndex({Duration? maxAge}) async {
    try {
      final r = await client.get(Uri.parse('$dataBase/v1/stations/index.json')).timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return null;
      final c = (jsonDecode(utf8.decode(r.bodyBytes)) as Map)['countries'] as Map?;
      bool fresh(Object? v) {
        final d = v is Map ? DateTime.tryParse('${v['updated']}') : null;
        return maxAge == null || d == null || DateTime.now().difference(d) <= maxAge;
      }

      return c == null ? null : {for (final e in c.entries) if (fresh(e.value)) e.key as String};
    } catch (_) {
      return null;
    }
  }
}
