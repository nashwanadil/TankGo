import 'package:flutter_test/flutter_test.dart';
import 'package:fuelprices/data.dart';

Entry _e(double p) => Entry(DateTime(2026, 11, 23), {'e95': p}, null, 'EUR', 'L', 'weekly', 'test');

Series _h(List<double> weekly) => Series('EUR', 'L', [
  for (var i = 0; i < weekly.length; i++) (DateTime(2026, 11, 23).subtract(Duration(days: 7 * (weekly.length - 1 - i))), weekly[i]),
]);

void main() {
  test('carries the price forward with the average daily change of the last 4 weeks', () {
    // -2.8 ct over 28 days = -0.1 ct/day; 3 days later -> -0.3 ct.
    final est = estimateNow(_e(1.572), 'e95', _h([1.600, 1.593, 1.586, 1.579, 1.572]), DateTime(2026, 11, 26))!;
    expect(est, closeTo(1.569, 1e-9));
  });

  test('same day equals the official price', () {
    expect(estimateNow(_e(1.572), 'e95', _h([1.600, 1.586, 1.572]), DateTime(2026, 11, 23)), closeTo(1.572, 1e-9));
  });

  test('hidden without enough history', () {
    expect(estimateNow(_e(1.5), 'e95', null, DateTime(2026, 11, 26)), isNull);
    expect(estimateNow(_e(1.5), 'e95', _h([1.6, 1.5]), DateTime(2026, 11, 26)), isNull);
  });

  test('change is capped at 5 %', () {
    final est = estimateNow(_e(1.0), 'e95', _h([2.0, 1.5, 1.0]), DateTime(2026, 12, 7))!;
    expect(est, closeTo(0.95, 1e-9));
  });

  test('hidden while a tax change lies in the period used, back once it is older', () {
    final h = _h([1.600, 1.593, 1.586, 1.579, 1.572]); // 26 Oct - 23 Nov
    double? at(DateTime step, [DateTime? now]) => estimateNow(_e(1.572), 'e95', h, now ?? DateTime(2026, 11, 26), steps: [step]);
    expect(at(DateTime(2026, 11, 25)), isNull); // after the last official price
    expect(at(DateTime(2026, 11, 2)), isNull); // would look like a trend
    expect(at(DateTime(2026, 10, 26)), isNotNull);
    expect(at(DateTime(2026, 11, 27)), isNotNull); // not yet in force
  });

  test('pending tax change: Germany since 1 January 2027, not for LPG', () {
    final e = Entry(DateTime(2026, 12, 28), {'diesel': 2.086}, null, 'EUR', 'L', 'weekly', 'test');
    expect(pendingTaxStep(e, 'DE', 'diesel', DateTime(2026, 12, 31)), isNull);
    expect(pendingTaxStep(e, 'DE', 'diesel', DateTime(2027, 1, 2)), DateTime(2027, 1, 1));
    expect(pendingTaxStep(e, 'DE', 'lpg', DateTime(2027, 1, 2)), isNull);
    expect(pendingTaxStep(e, 'FR', 'diesel', DateTime(2027, 1, 2)), isNull);
  });

  test('tax changes from the remote config are added, nonsense is ignored', () {
    addTaxSteps({'XX': ['2027-03-01', 'nonsense'], 'YY': 5});
    expect(taxStepsFor('XX', 'e95'), [DateTime(2027, 3, 1)]);
    expect(taxStepsFor('YY', 'e95'), isEmpty);
    addTaxSteps('nonsense');
  });
}
