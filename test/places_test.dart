import 'package:flutter_test/flutter_test.dart';
import 'package:fuelprices/places.dart';
import 'package:fuelprices/stations.dart';

Station _s(String id, String city, double lat, double lon) => Station(id, id, '', city, lat, lon, const {'e95': 1.8}, null);

void main() {
  final places = placesOf(
    StationFile('IT', '', '', [
      for (var i = 0; i < 20; i++) _s('m$i', 'MILANO', 45.46, 9.19),
      _s('p', 'MILANO MARITTIMA', 44.28, 12.35),
      for (var i = 0; i < 3; i++) _s('r$i', 'ROMA', 41.9, 12.5),
      _s('x', 'ROMANO DI LOMBARDIA', 45.52, 9.75),
      _s('b', 'BOLZANO/BOZEN', 46.49, 11.35),
      _s('e', "REGGIO NELL'EMILIA", 44.7, 10.63),
      _s('s1', 'Saint-Denis', 48.93, 2.35),
      _s('s2', 'St Denis', 45.5, 9.3),
    ]),
  );
  List<String> q(String s) => [for (final p in findPlaces(places, s)) p.name];

  test('local, German, English and Arabic names find the town', () {
    for (final s in ['mil', 'Mailand', 'Milan', 'ميلانو', 'mail']) {
      expect(q(s).first, 'Milano', reason: s);
    }
    for (final s in ['Rom', 'Rome', 'روما']) {
      expect(q(s).first, 'Roma', reason: s);
    }
    expect(q('bozen'), ['Bolzano/Bozen']);
    expect(q('reggio nell emilia'), ["Reggio Nell'Emilia"]);
    expect(q('m'), isEmpty);
    expect(q('zzz'), isEmpty);
  });

  test('towns with the same name stay apart and get a landmark', () {
    final d = findPlaces(places, 'saint denis');
    expect(d.length, 2);
    expect(landmark(places, d.firstWhere((p) => p.lat < 46))!.name, 'Milano');
  });
}
