import 'dart:convert';

import 'package:material_ui/material_ui.dart' show TextField, Icons, CalendarDatePicker, Scrollable, ScrollableState;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fuelprices/app.dart';
import 'package:fuelprices/data.dart';
import 'package:fuelprices/premium.dart';
import 'package:fuelprices/settings.dart';

// Dates are relative to today: the app marks data older than 14 days as stale (no calendar icon).
final _today = DateTime.now().copyWith(hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0);
String _iso(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
final _hist0 = _today.subtract(const Duration(days: 58)); // 30 history days, the last 29 days before "latest" (outside the 28-day estimate window)
final _picked = _hist0.add(const Duration(days: 14)); // price 2.140, more than 30 days before "latest"

/// Opens the previous month in the calendar when the picked day is not in the month it opens on.
Future<void> _pickDay(WidgetTester t) async {
  if (_picked.month != _hist0.add(const Duration(days: 29)).month) {
    await t.tap(find.byTooltip('Previous month'));
    await t.pumpAndSettle();
  }
  await t.tap(find.text('${_picked.day}'));
  await t.pumpAndSettle();
}

final _latest = jsonEncode({
  'countries': {
    'NL': {
      'date': _iso(_today),
      'prices': {'e95': 2.151, 'diesel': 2.294, 'lpg': 1.028},
      'prev': {'e95': 2.148, 'diesel': 2.29, 'lpg': 1.011},
      'currency': 'EUR',
      'unit': 'L',
      'frequency': 'daily',
      'source': 'CBS',
    },
    'US': {
      'date': _iso(_today),
      'prices': {'e95': 3.0, 'diesel': 3.8},
      'prev': null,
      'currency': 'USD',
      'unit': 'gal',
      'frequency': 'weekly',
      'source': 'EIA',
    },
  },
});
final _hist = jsonEncode({
  'currency': 'EUR',
  'unit': 'L',
  'points': {
    for (var i = 0; i < 30; i++) _iso(_hist0.add(Duration(days: i))): {'e95': 2.0 + i / 100},
  },
});

void main() {
  testWidgets('first run: language -> country -> note -> prices', (t) async {
    SharedPreferences.setMockInitialValues({});
    final api = Api(MockClient((r) async => http.Response(r.url.path.contains('history') ? _hist : _latest, 200)));
    final s = Settings(await SharedPreferences.getInstance());
    await t.pumpWidget(TankGoApp(settings: s, api: api, premium: Premium(await SharedPreferences.getInstance(), billing: false)));
    await t.pumpAndSettle();
    expect(find.text('Deutsch'), findsOneWidget);
    await t.ensureVisible(find.text('Deutsch'));
    await t.tap(find.text('Deutsch'));
    await t.pumpAndSettle();
    expect(find.text('Land wählen'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Neder');
    await t.pumpAndSettle();
    await t.tap(find.text('Nederland'));
    await t.pumpAndSettle();
    expect(find.text('Hinweis'), findsOneWidget);
    await t.tap(find.text('Verstanden'));
    await t.pumpAndSettle();
    expect(find.textContaining('2,151'), findsWidgets);
    expect(find.textContaining('CBS'), findsOneWidget);
    expect(s.noteSeen, true);
    expect(s.country, 'NL');
  });

  testWidgets('returning user skips onboarding and note', (t) async {
    SharedPreferences.setMockInitialValues({'lang': 'en', 'country': 'US', 'noteSeen': true});
    final api = Api(MockClient((r) async => http.Response(r.url.path.contains('history') ? _hist : _latest, 200)));
    final s = Settings(await SharedPreferences.getInstance());
    await t.pumpWidget(TankGoApp(settings: s, api: api, premium: Premium(await SharedPreferences.getInstance(), billing: false)));
    await t.pumpAndSettle();
    expect(find.text('Please note'), findsNothing);
    expect(find.textContaining('\$3.000 /gal'), findsOneWidget);
  });

  testWidgets('calendar: pick a past date shows its price', (t) async {
    SharedPreferences.setMockInitialValues({'lang': 'en', 'country': 'US', 'noteSeen': true, 'p_life': true});
    final api = Api(MockClient((r) async => http.Response(r.url.path.contains('history') ? _hist : _latest, 200)));
    final s = Settings(await SharedPreferences.getInstance());
    await t.pumpWidget(TankGoApp(settings: s, api: api, premium: Premium(await SharedPreferences.getInstance(), billing: false)));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.event));
    await t.pumpAndSettle();
    expect(find.byType(CalendarDatePicker), findsOneWidget);
    await _pickDay(t);
    expect(find.textContaining('\$2.140 /gal'), findsOneWidget);
    await t.tap(find.text('Latest'));
    await t.pumpAndSettle();
    expect(find.textContaining('\$3.000 /gal'), findsOneWidget);
  });

  testWidgets('chart: lifting the finger keeps the picked day in the hero until "Latest"', (t) async {
    SharedPreferences.setMockInitialValues({'lang': 'en', 'country': 'US', 'noteSeen': true, 'p_life': true});
    final api = Api(MockClient((r) async => http.Response(r.url.path.contains('history') ? _hist : _latest, 200)));
    final s = Settings(await SharedPreferences.getInstance());
    await t.pumpWidget(TankGoApp(settings: s, api: api, premium: Premium(await SharedPreferences.getInstance(), billing: false)));
    await t.pumpAndSettle();
    expect(find.text('Latest'), findsNothing);
    await t.scrollUntilVisible(find.byWidgetPredicate((w) => w.runtimeType.toString() == 'LineChart'), 200, scrollable: find.byType(Scrollable).first);
    await t.pumpAndSettle();
    final box = t.getRect(find.byWidgetPredicate((w) => w.runtimeType.toString() == 'LineChart'));
    await t.ensureVisible(find.byWidgetPredicate((w) => w.runtimeType.toString() == 'LineChart'));
    await t.pumpAndSettle();
    final r = t.getRect(find.byWidgetPredicate((w) => w.runtimeType.toString() == 'LineChart'));
    expect(box.width, r.width);
    await t.tapAt(Offset(r.left + 50, r.center.dy)); // an early day, not the latest
    await t.pumpAndSettle();
    t.state<ScrollableState>(find.byType(Scrollable).first).position.jumpTo(0); // hero is above the chart
    await t.pumpAndSettle();
    expect(find.text('Latest'), findsOneWidget); // still shown after lifting the finger
    expect(find.textContaining('\$2.000 /gal'), findsOneWidget); // hero stays on the picked day
    await t.ensureVisible(find.text('Latest'));
    await t.pumpAndSettle();
    await t.tap(find.text('Latest'));
    await t.pumpAndSettle();
    expect(find.text('Latest'), findsNothing);
    expect(find.textContaining('\$3.000 /gal'), findsOneWidget);
  });

  testWidgets('calendar: free user is sent to the paywall for dates older than 30 days', (t) async {
    SharedPreferences.setMockInitialValues({'lang': 'en', 'country': 'US', 'noteSeen': true});
    final api = Api(MockClient((r) async => http.Response(r.url.path.contains('history') ? _hist : _latest, 200)));
    final s = Settings(await SharedPreferences.getInstance());
    await t.pumpWidget(TankGoApp(settings: s, api: api, premium: Premium(await SharedPreferences.getInstance(), billing: false)));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.event));
    await t.pumpAndSettle();
    await _pickDay(t);
    expect(find.text('Unlock TankGo Premium'), findsOneWidget);
    expect(find.textContaining('\$2.140 /gal'), findsNothing);
  });

  test('gallon conversion', () {
    final e = Entry(DateTime(2026), {'e95': 3.785}, null, 'USD', 'gal', 'weekly', 'EIA');
    expect(e.perLitre(3.78541), closeTo(1.0, 1e-6));
  });
}
