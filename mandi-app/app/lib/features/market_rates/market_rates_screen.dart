import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';

import '../../l10n/generated/app_localizations.dart';
import 'geo.dart';
import 'sample_markets.dart';

/// Market rates: "Nearby" (GPS, or a chosen district) and "Other areas" (search).
/// Today's prices come from prices/{day}/markets/{marketId} (written nightly by
/// fetchDailyPrices); the list of markets comes from the market master.
class MarketRatesScreen extends StatelessWidget {
  const MarketRatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.marketRates),
          bottom: TabBar(tabs: [Tab(text: l.nearbyMarkets), Tab(text: l.searchMarkets)]),
        ),
        body: const TabBarView(children: [_NearbyTab(), _SearchTab()]),
      ),
    );
  }
}

class _NearbyTab extends StatefulWidget {
  const _NearbyTab();

  @override
  State<_NearbyTab> createState() => _NearbyTabState();
}

class _NearbyTabState extends State<_NearbyTab> {
  List<NearbyMarket>? _nearby;
  bool _loading = false;
  String? _error;

  Future<void> _locate() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) throw Exception('location-off');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw Exception('denied');
      }
      // Low accuracy is enough to find markets and uses less battery. The position is never stored.
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.low),
      );
      setState(() => _nearby = nearestMarkets(pos.latitude, pos.longitude, sampleMarkets, radiusKm: 100));
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final nearby = _nearby;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(l.locationWhy, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _loading ? null : _locate,
          icon: _loading
              ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.my_location),
          label: Text(l.useMyLocation),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.comingSoon))),
          icon: const Icon(Icons.map_outlined),
          label: Text(l.pickDistrict),
        ),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(l.errGeneric)),
        if (nearby != null)
          for (final n in nearby)
            Card(
              child: ListTile(
                leading: const Icon(Icons.storefront_outlined),
                title: Text(n.market.name),
                subtitle: Text('${n.market.district} · ${l.kmAway(n.distanceKm.toStringAsFixed(1))}'),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
      ],
    );
  }
}

class _SearchTab extends StatelessWidget {
  const _SearchTab();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l.searchMarkets)),
        const SizedBox(height: 12),
        for (final m in sampleMarkets)
          ListTile(title: Text(m.name), subtitle: Text('${m.district}, ${m.state}')),
      ],
    );
  }
}
