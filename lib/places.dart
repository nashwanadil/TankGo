import 'stations.dart';

/// A town with fuel stations; [lat]/[lon] is the middle of its stations.
class Place {
  final String cc, name;
  final double lat, lon;
  final int count;
  Place(this.cc, this.name, this.lat, this.lon, this.count);

  /// Folded once: a country has thousands of towns and the search runs on every key press.
  late final key = foldText(name);
}

const _plain = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'æ': 'ae', 'ç': 'c', 'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', //
  'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ñ': 'n', 'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'œ': 'oe', //
  'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ÿ': 'y', 'ß': 'ss', 'أ': 'ا', 'إ': 'ا', 'آ': 'ا', 'ة': 'ه', 'ى': 'ي', 'ی': 'ي', 'ک': 'ك', //
};

const _blanks = {' ', '-', "'", '’', '`', '.', '/', '(', ')', ','};

/// Lower case, no accents, hyphens and apostrophes as blanks, "St" as "Saint": for comparing what people type.
String foldText(String s) {
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final c = String.fromCharCode(r);
    b.write(_plain[c] ?? (_blanks.contains(c) ? ' ' : c));
  }
  return [
    for (final w in b.toString().split(' '))
      if (w.isNotEmpty) switch (w) { 'st' => 'saint', 'ste' => 'sainte', _ => w },
  ].join(' ');
}

/// "REGGIO NELL'EMILIA" -> "Reggio Nell'Emilia"; names that are not all capitals stay as they are.
String prettyPlace(String s) {
  s = s.trim();
  if (s != s.toUpperCase()) return s;
  return s.toLowerCase().replaceAllMapped(RegExp(r"(^|[\s\-'’/(])(\S)"), (m) => '${m[1]}${m[2]!.toUpperCase()}');
}

/// Foreign names of well-known cities (German, English, Arabic, Persian) -> folded local name.
/// Names that only differ by accents, or that are the start of the local name, need no entry.
final _aliases = {
  for (final e in const {
    'Mailand': 'milano', 'Rom': 'roma', 'Rome': 'roma', 'Venedig': 'venezia', 'Venice': 'venezia', 'Venise': 'venezia', //
    'Florenz': 'firenze', 'Florence': 'firenze', 'Neapel': 'napoli', 'Naples': 'napoli', 'Turin': 'torino', 'Genua': 'genova', 'Genoa': 'genova', //
    'Bozen': 'bolzano', 'Meran': 'merano', 'Brixen': 'bressanone', 'Trient': 'trento', 'Triest': 'trieste', 'Padua': 'padova', 'Mantua': 'mantova', 'Syrakus': 'siracusa', 'Syracuse': 'siracusa', //
    'Straßburg': 'strasbourg', 'Strasburg': 'strasbourg', 'Nizza': 'nice', 'Mülhausen': 'mulhouse', 'Marseilles': 'marseille', 'Seville': 'sevilla', 'Saragossa': 'zaragoza', //
    'روما': 'roma', 'رم': 'roma', 'ميلانو': 'milano', 'میلان': 'milano', 'البندقية': 'venezia', 'ونیز': 'venezia', 'فلورنسا': 'firenze', 'فلورانس': 'firenze', 'نابولي': 'napoli', 'ناپل': 'napoli', //
    'تورينو': 'torino', 'جنوة': 'genova', 'بولونيا': 'bologna', 'فيرونا': 'verona', 'باليرمو': 'palermo', 'باري': 'bari', 'بولزانو': 'bolzano', 'ترييستي': 'trieste', //
    'باريس': 'paris', 'پاریس': 'paris', 'ليون': 'lyon', 'مرسيليا': 'marseille', 'مارسی': 'marseille', 'نيس': 'nice', 'ستراسبورغ': 'strasbourg', 'تولوز': 'toulouse', 'بوردو': 'bordeaux', 'ليل': 'lille', 'نانت': 'nantes', //
    'مدريد': 'madrid', 'مادرید': 'madrid', 'برشلونة': 'barcelona', 'بارسلون': 'barcelona', 'فالنسيا': 'valencia', 'إشبيلية': 'sevilla', 'ملقة': 'malaga', 'غرناطة': 'granada', 'سرقسطة': 'zaragoza', 'قرطبة': 'cordoba', //
  }.entries)
    foldText(e.key): e.value,
};

double _median(List<double> v) => (v..sort())[v.length ~/ 2];

/// Towns of a country file. Towns with the same name more than 20 km apart are kept separate.
List<Place> placesOf(StationFile f) {
  final groups = <String, List<List<Station>>>{};
  for (final s in f.stations) {
    final k = foldText(s.city);
    if (k.isEmpty) continue;
    final same = groups.putIfAbsent(k, () => []);
    final g = same.where((g) => haversineKm(g.first.lat, g.first.lon, s.lat, s.lon) <= 20).firstOrNull;
    g == null ? same.add([s]) : g.add(s);
  }
  return [
    for (final same in groups.values)
      for (final g in same) Place(f.cc, prettyPlace(g.first.city), _median([for (final s in g) s.lat]), _median([for (final s in g) s.lon]), g.length),
  ];
}

/// Best matches for [query]: same name first, then names starting with it, then names with a word starting with it;
/// more stations first within each group.
List<Place> findPlaces(List<Place> all, String query, {int limit = 12}) {
  final q = foldText(query);
  if (q.length < 2) return const [];
  final local = q.length < 3 ? <String>{} : {for (final a in _aliases.entries) if (a.key.startsWith(q)) a.value};
  final exact = _aliases[q];
  final hits = <(int, Place)>[];
  for (final p in all) {
    final n = p.key;
    final int rank;
    if (n == q || n == exact) {
      rank = 0;
    } else if (n.startsWith(q) || local.any((l) => n == l || n.startsWith('$l '))) {
      rank = 1;
    } else if (n.contains(' $q')) {
      rank = 2;
    } else {
      continue;
    }
    hits.add((rank, p));
  }
  hits.sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : (a.$2.count != b.$2.count ? b.$2.count - a.$2.count : a.$2.name.compareTo(b.$2.name)));
  return [for (final h in hits.take(limit)) h.$2];
}

/// The nearest larger town, to tell places with the same name apart; null when [p] is one itself or none is known.
Place? landmark(List<Place> all, Place p) {
  if (p.count >= 15) return null;
  Place? best;
  var km = double.infinity;
  for (final x in all) {
    if (x.count < 15) continue;
    final d = haversineKm(p.lat, p.lon, x.lat, x.lon);
    if (d < km) (best, km) = (x, d);
  }
  return best;
}
