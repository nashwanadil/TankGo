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
}
