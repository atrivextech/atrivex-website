import 'package:flutter_test/flutter_test.dart';
import 'package:mandi_app/core/format/money.dart';
import 'package:mandi_app/features/market_rates/geo.dart';
import 'package:mandi_app/features/market_rates/sample_markets.dart';

void main() {
  test('Indian currency grouping', () {
    expect(formatPaise(12345600), '₹1,23,456');
    expect(formatPaise(499900), '₹4,999');
    expect(formatPaise(15050, showPaise: true), '₹150.50');
  });

  test('parses typed rupees into paise', () {
    expect(parseRupeesToPaise('1,50,000'), 15000000);
    expect(parseRupeesToPaise('1500.5'), 150050);
    expect(parseRupeesToPaise('₹ 99.99'), 9999);
    expect(parseRupeesToPaise('12.345'), isNull);
    expect(parseRupeesToPaise('abc'), isNull);
  });

  test('nearest markets from Shivamogga', () {
    final near = nearestMarkets(13.9299, 75.5681, sampleMarkets, radiusKm: 40);
    expect(near.first.market.name, 'Shivamogga');
    expect(near.map((n) => n.market.name), contains('Bhadravathi'));
    expect(near.map((n) => n.market.name), isNot(contains('Sirsi')));
    final km = haversineKm(13.9299, 75.5681, 14.1667, 75.0333);
    expect(km, inInclusiveRange(55, 70));
  });
}
