import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fuelprices/data.dart';
import 'package:fuelprices/fill_log.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

var _i = 0;
Fill _f(String day, double? odo, double l, {double p = 2, bool full = true, bool missed = false, String fuel = 'diesel', String cc = 'DE', String place = ''}) =>
    Fill(id: '${_i++}'.padLeft(4, '0'), date: DateTime.parse(day), cc: cc, fuel: fuel, litres: l, price: p, total: l * p, odo: odo, full: full, missed: missed, place: place);

Future<FillLog> _log([Map<String, Object> init = const {}]) async {
  SharedPreferences.setMockInitialValues(init);
  return FillLog(await SharedPreferences.getInstance());
}

void main() {
  group('consumption', () {
    test('between two complete fill-ups; the first litres do not count', () {
      final a = _f('2026-10-01', 1000, 30), b = _f('2026-10-10', 1500, 35);
      final s = segmentsOf([b, a]);
      expect(s.keys, [b.id]);
      expect(s[b.id]!.per100, closeTo(7, 1e-9));
      expect(s[b.id]!.cost, closeTo(70, 1e-9));
    });

    test('partial fill-ups are added to the next complete one', () {
      final c = _f('2026-10-20', 2000, 40);
      final s = segmentsOf([_f('2026-10-01', 1000, 30), _f('2026-10-10', 1500, 20, full: false), _f('2026-10-12', null, 10, full: false), c]);
      expect(s.keys, [c.id]);
      expect(s[c.id]!.per100, closeTo(7, 1e-9));
    });

    test('a forgotten fill-up or a missing odometer breaks the chain, the next one works again', () {
      final d = _f('2026-10-30', 3000, 60);
      expect(segmentsOf([_f('2026-10-01', 1000, 30), _f('2026-10-20', 2000, 40, missed: true), d]).keys, [d.id]);
      expect(segmentsOf([_f('2026-10-01', 1000, 30), _f('2026-10-20', null, 40), d]), isEmpty);
    });

    test('a forgotten fill-up before a partial one breaks the chain too', () {
      expect(segmentsOf([_f('2026-10-01', 1000, 30), _f('2026-10-10', 1500, 20, full: false, missed: true), _f('2026-10-20', 2000, 40)]), isEmpty);
    });

    test('fuels do not mix', () {
      final b = _f('2026-10-10', 1500, 35);
      final s = segmentsOf([_f('2026-10-01', 1000, 30), _f('2026-10-05', 80000, 50, fuel: 'e95'), b]);
      expect(s[b.id]!.per100, closeTo(7, 1e-9));
      expect(s.length, 1);
    });
  });

  test('odometer must rise with the date', () {
    final l = [_f('2026-10-01', 1000, 30), _f('2026-10-20', 2000, 30)];
    bool fits(double o, String d) => odoFits(l, id: null, date: DateTime.parse(d), fuel: 'diesel', odo: o);
    expect(fits(1500, '2026-10-10'), isTrue);
    expect(fits(900, '2026-10-10'), isFalse);
    expect(fits(2100, '2026-10-10'), isFalse);
    expect(fits(2100, '2026-10-21'), isTrue);
  });

  test('official average: last price, one week at most, never across a tax change', () {
    final s = Series('EUR', 'L', [(DateTime(2026, 12, 21), 2.078), (DateTime(2026, 12, 28), 2.086)]);
    final step = [DateTime(2027, 1, 1)];
    expect(officialOn(s, DateTime(2026, 12, 27)), 2.078);
    expect(officialOn(s, DateTime(2026, 12, 31), steps: step), 2.086);
    expect(officialOn(s, DateTime(2027, 1, 1), steps: step), isNull);
    expect(officialOn(s, DateTime(2027, 1, 2)), 2.086);
    expect(officialOn(s, DateTime(2027, 1, 5)), isNull);
    expect(officialOn(s, DateTime(2026, 12, 1)), isNull);
    expect(officialOn(Series('USD', 'gal', [(DateTime(2026, 12, 28), 3.78541)]), DateTime(2026, 12, 28)), closeTo(1, 1e-9));
  });

  test('saved, restored, averaged and compared', () async {
    final log = await _log();
    await log.put(_f('2026-12-01', 1000, 30, p: 2.0));
    await log.put(_f('2026-12-29', 1500, 35, p: 2.0, place: 'Aral, Köln'));
    expect(log.average('diesel'), closeTo(7, 1e-9));
    expect(log.average('e95'), isNull);
    final api = Api(MockClient((r) async => http.Response(jsonEncode({'currency': 'EUR', 'unit': 'L', 'points': {'2026-12-28': {'diesel': 2.086}}}), 200)));
    await log.resolveRefs(api);
    final again = FillLog(await SharedPreferences.getInstance());
    expect(again.fills.first.place, 'Aral, Köln');
    expect(again.fills.first.ref, 2.086);
    expect(again.fills.last.ref, isNull);
    await again.remove(again.fills.first.id);
    expect(again.fills.length, 1);
  });

  test('unreadable data is kept aside', () async {
    final log = await _log({'fillLog': '{broken'});
    expect(log.fills, isEmpty);
    expect((await SharedPreferences.getInstance()).getString('fillLog_broken'), '{broken');
  });

  test('CSV round trip without duplicates; formulas are neutralised', () async {
    final a = await _log();
    await a.put(_f('2026-12-01', 1000, 30.25, p: 1.999, place: 'Shell "Nord", Köln'));
    await a.put(_f('2026-12-09', null, 12, full: false, missed: true, place: '=1+1'));
    final csv = a.toCsv();
    expect(csv, contains("'=1+1"));
    expect(await a.addCsv(csv), 0);
    final b = await _log();
    expect(await b.addCsv('\uFEFF$csv'), 2);
    expect(b.fills.last.place, 'Shell "Nord", Köln');
    expect(b.fills.first.place, '=1+1');
    expect([b.fills.first.full, b.fills.first.missed, b.fills.first.odo], [false, true, null]);
    expect(await b.addCsv('a,b,c\n1,2,3'), isNull);
    expect(await b.addCsv(''), isNull);
  });
}
