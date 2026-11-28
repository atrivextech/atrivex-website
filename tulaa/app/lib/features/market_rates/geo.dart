import 'dart:math' as math;

class MarketPoint {
  const MarketPoint({required this.id, required this.name, required this.district, required this.state, required this.lat, required this.lng});

  /// Same id format as the server: "karnataka__shivamogga__sagar".
  final String id;
  final String name;
  final String district;
  final String state;
  final double lat;
  final double lng;
}

class NearbyMarket {
  const NearbyMarket(this.market, this.distanceKm);
  final MarketPoint market;
  final double distanceKm;
}

const _earthRadiusKm = 6371.0;
double _rad(double deg) => deg * math.pi / 180;

/// Great-circle distance — calculated on the phone, so no paid Maps API is needed.
double haversineKm(double lat1, double lng1, double lat2, double lng2) {
  final dLat = _rad(lat2 - lat1);
  final dLng = _rad(lng2 - lng1);
  final h = math.pow(math.sin(dLat / 2), 2) +
      math.cos(_rad(lat1)) * math.cos(_rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
  return 2 * _earthRadiusKm * math.asin(math.min(1, math.sqrt(h)));
}

/// Markets within [radiusKm] of a point, nearest first.
List<NearbyMarket> nearestMarkets(double lat, double lng, List<MarketPoint> markets, {double radiusKm = 50, int limit = 20}) {
  final list = [
    for (final m in markets) NearbyMarket(m, (haversineKm(lat, lng, m.lat, m.lng) * 10).round() / 10),
  ]..removeWhere((n) => n.distanceKm > radiusKm);
  list.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
  return list.take(limit).toList();
}
