import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fuelprices/data.dart';
import 'package:fuelprices/fill_log.dart';
import 'package:fuelprices/settings.dart';
import 'package:fuelprices/strings.dart';
import 'package:fuelprices/ui/compare_page.dart';
import 'package:fuelprices/ui/log_page.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(initializeDateFormatting);

  final today = DateTime.now();
  final api = Api(
    MockClient((r) async {
      if (r.url.path.endsWith('index.json')) return http.Response('{"countries":{}}', 200);
      return http.Response(jsonEncode({'currency': 'EUR', 'unit': 'L', 'points': {isoDay(today): {'diesel': 2.1}}}), 200);
    }),
  );

  Future<Settings> open(WidgetTester t) async {
    SharedPreferences.setMockInitialValues({'lang': 'en', 'country': 'FR', 'fuel': 'diesel'});
    final s = Settings(await SharedPreferences.getInstance());
    t.view.physicalSize = const Size(1080, 3000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: LogPage(api: api, settings: s)));
    await t.pumpAndSettle();
    return s;
  }

  Future<void> type(WidgetTester t, String key, String v) async {
    await t.enterText(find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(TextField)), v);
    await t.pump();
  }

  String value(WidgetTester t, String key) => t.widget<TextField>(find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(TextField))).controller!.text;

  testWidgets('add a fill-up: price and total complete each other, then it is compared', (t) async {
    final s = await open(t);
    expect(find.text(txLang('en', 'logEmpty')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('logAdd')));
    await t.pumpAndSettle();
    expect(t.widget<FilledButton>(find.byKey(const ValueKey('fillSave'))).onPressed, isNull);
    await type(t, 'fillLitres', '40');
    await type(t, 'fillPrice', '2,05');
    expect(value(t, 'fillTotal'), '82.00');
    await type(t, 'fillTotal', '80');
    expect(value(t, 'fillPrice'), '2.000');
    await type(t, 'fillLitres', '50');
    expect(value(t, 'fillPrice'), '1.600'); // the typed total stays
    await type(t, 'fillLitres', '40');
    await type(t, 'fillOdo', '10000');
    await t.tap(find.byKey(const ValueKey('fillSave')));
    await t.pumpAndSettle();
    expect(s.log.fills.single.total, 80);
    expect(find.text('10 ct/L below average'), findsOneWidget);
    expect(find.text('Saved vs. average in ${today.year}'), findsOneWidget);
    expect(s.consumption('diesel'), 6.5);
  });

  testWidgets('a wrong odometer cannot be saved; delete asks first', (t) async {
    final s = await open(t);
    await s.log.put(Fill(id: '1', date: DateTime(today.year - 1, 1, 5), cc: 'FR', fuel: 'diesel', litres: 40, price: 2, total: 80, odo: 9000));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('logAdd')));
    await t.pumpAndSettle();
    await type(t, 'fillLitres', '35');
    await type(t, 'fillPrice', '2');
    await type(t, 'fillOdo', '8000');
    expect(find.byKey(const ValueKey('odoBad')), findsOneWidget);
    expect(t.widget<FilledButton>(find.byKey(const ValueKey('fillSave'))).onPressed, isNull);
    await type(t, 'fillOdo', '9500');
    await t.tap(find.byKey(const ValueKey('fillSave')));
    await t.pumpAndSettle();
    expect(s.consumption('diesel'), closeTo(7, 1e-9));
    await t.tap(find.byKey(const ValueKey('fill_1')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('logDelete')));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete'));
    await t.pumpAndSettle();
    expect(s.log.fills.length, 1);
  });

  test('driving abroad: 27.95 € saved at 7 L/100 km and 2.086 €/L pays off up to 95 km', () {
    expect(worthKm(saving: 27.95, consumption: 7, price: 2.086), closeTo(95.7, 0.1));
  });
}
