import 'package:flutter_test/flutter_test.dart';
import 'package:fuelprices/ui/fmt.dart';

void main() {
  test('chart steps are round and give a handful of lines', () {
    expect(niceStep(1.2), closeTo(0.2, 1e-9));
    expect(niceStep(0.8), closeTo(0.2, 1e-9));
    expect(niceStep(0.04), closeTo(0.01, 1e-9));
    expect(niceStep(0.02), closeTo(0.01, 1e-9));
    for (var r = 0.02; r < 20; r *= 1.07) {
      expect(r / niceStep(r), inInclusiveRange(2 - 1e-9, 7), reason: '$r');
    }
  });

  test('input fields use the decimal sign of the language, without grouping', () {
    expect(inputText(1234.5, 2, 'de'), '1234,50');
    expect(inputText(1234.5, 2, 'en'), '1234.50');
    expect(inputText(6.5, 1, 'ku'), '6.5');
  });
}
