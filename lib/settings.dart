import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fill_log.dart';

class Settings extends ChangeNotifier {
  Settings(this._p);
  final SharedPreferences _p;

  late final FillLog log = FillLog(_p);

  /// L/100 km for every calculation: measured from the fuel log, else what the driver typed last.
  double consumption(String fuel) => log.average(fuel) ?? _p.getDouble('consumption') ?? 6.5;

  /// Does not notify: the page that changes it shows it already.
  Future<void> setConsumption(double v) async {
    if (v > 0 && v < 100) await _p.setDouble('consumption', v);
  }

  String? get lang => _p.getString('lang');
  String? get country => _p.getString('country');
  bool get onboarded => lang != null && country != null;
  bool get noteSeen => _p.getBool('noteSeen') ?? false;
  /// Page opened at every launch: 'home', 'stations' or 'trip'.
  String get startPage => _p.getString('startPage') ?? 'home';
  /// The how-it-works card of the trip planner was closed by the user.
  bool get tripHelpHidden => _p.getBool('tripHelpHidden') ?? false;
  /// Colour theme id (see palettes in ui/brand.dart).
  String get palette => _p.getString('palette') ?? 'burgundy';
  String get fuel => _p.getString('fuel') ?? 'e95';
  ThemeMode get theme => ThemeMode.values.firstWhere((m) => m.name == _p.getString('theme'), orElse: () => ThemeMode.system);

  Future<void> setLang(String v) async {
    await _p.setString('lang', v);
    notifyListeners();
  }

  Future<void> setCountry(String v) async {
    await _p.setString('country', v);
    notifyListeners();
  }

  Future<void> setFuel(String v) async {
    await _p.setString('fuel', v);
    notifyListeners();
  }

  Future<void> setStartPage(String v) async {
    await _p.setString('startPage', v);
    notifyListeners();
  }

  Future<void> setTripHelpHidden(bool v) async {
    await _p.setBool('tripHelpHidden', v);
    notifyListeners();
  }

  Future<void> setPalette(String v) async {
    await _p.setString('palette', v);
    notifyListeners();
  }

  Future<void> setTheme(ThemeMode m) async {
    await _p.setString('theme', m.name);
    notifyListeners();
  }

  Future<void> setNoteSeen() async {
    await _p.setBool('noteSeen', true);
  }
}
