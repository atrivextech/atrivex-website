import 'package:cropyard/features/deliveries/settlement_preview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('preview matches the server settlement maths (same example as functions tests)', () {
    final p = previewSettlement([
      LineInput(grade: 'rashi', bags: 10, grossKg: 705, tareKgPerBag: 0.5, sampleKg: 0, ratePerQuintalPaise: 5500000),
      LineInput(grade: 'chali', bags: 2, grossKg: 140.25, tareKgPerBag: 0.5, sampleKg: 0.25, ratePerQuintalPaise: 4500000),
    ], [
      {'code': 'hamali', 'type': 'perBag', 'valuePaise': 1500},
      {'code': 'commission', 'type': 'percent', 'valueBps': 150},
      {'code': 'transport', 'type': 'flat', 'valuePaise': 50000},
    ]);
    expect(p.lineNetGrams, [700000, 139000]);
    expect(p.lineAmounts, [38500000, 6255000]);
    expect(p.grossPaise, 44755000);
    expect(p.deductions.map((d) => d.value).toList(), [18000, 671325, 50000]);
    expect(p.netPaise, 44755000 - 18000 - 671325 - 50000);
    expect(p.totalBags, 12);
  });
}
