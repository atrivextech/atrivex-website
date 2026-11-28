import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/plans.dart';
import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/scope/app_scope.dart';
import '../../core/session/session.dart';
import '../../data/crops.dart';
import '../../data/repo.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/common.dart';
import 'geo.dart';
import 'sample_markets.dart';

/// Market rates screen (own tab in the owner app, also opened from onboarding).
class MarketRatesScreen extends StatelessWidget {
  const MarketRatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final session = AppScope.of(context).session;
    return Scaffold(
      appBar: AppBar(title: Text(l.marketRates)),
      body: const MarketRatesBody(),
      floatingActionButton: session.isStaffApp && session.member?.role != 'staff'
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.campaign_outlined),
              label: Text(l.sendTodaysRate),
              onPressed: () => _broadcast(context, session),
            )
          : null,
    );
  }

  Future<void> _broadcast(BuildContext context, Session session) async {
    final l = AppLocalizations.of(context);
    if (!session.has(Feature.rateBroadcast)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.upgradeToUnlock(l.premiumOnly))));
      return;
    }
    final locale = Localizations.localeOf(context).languageCode;
    final crop = await Crops.load(session.mandi?.crops.firstOrNull ?? 'arecanut');
    if (!context.mounted) return;
    var grade = crop.grades.first;
    final rate = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.sendTodaysRate),
        content: StatefulBuilder(
          builder: (c, setState) => Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              initialValue: grade.id,
              decoration: InputDecoration(labelText: l.grade),
              items: [for (final g in crop.grades) DropdownMenuItem(value: g.id, child: Text(g.label(locale)))],
              onChanged: (v) => setState(() => grade = crop.grades.firstWhere((g) => g.id == v)),
            ),
            TextField(controller: rate, autofocus: true, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: l.ratePerQuintal)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.share)),
        ],
      ),
    );
    final paise = parseRupeesToPaise(rate.text);
    rate.dispose();
    if (ok != true || paise == null || !context.mounted) return;
    await runGuarded(context, () => session.repo!.add('rateBroadcasts', {
          'cropId': crop.id,
          'cropName': crop.name(locale),
          'grade': grade.id,
          'gradeName': grade.label(locale),
          'ratePerQuintalPaise': paise,
          'dayKey': istDayKey(),
        }, uid: session.uid), success: l.rateSent);
  }
}

/// Nearby (GPS or district) and search, reading prices/{day}/markets/{id} written nightly by the server.
class MarketRatesBody extends StatelessWidget {
  const MarketRatesBody({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Column(children: [
        TabBar(tabs: [Tab(text: l.nearbyMarkets), Tab(text: l.searchMarkets)]),
        const Expanded(child: TabBarView(children: [_NearbyTab(), _SearchTab()])),
      ]),
    );
  }
}

/// Market master from Firestore (filled by the seed script and the nightly fetch); falls back to the
/// bundled sample until the backend is connected.
Future<List<MarketPoint>> loadMarkets(bool firebaseReady) async {
  if (!firebaseReady) return sampleMarkets;
  try {
    final snap = await Repo.db.collection('markets').where('lat', isGreaterThan: -90).get();
    final list = [
      for (final d in snap.docs)
        if (d.data()['lat'] is num && d.data()['lng'] is num)
          MarketPoint(
            id: d.id,
            name: '${d.data()['name']}',
            district: '${d.data()['district'] ?? ''}',
            state: '${d.data()['state'] ?? ''}',
            lat: (d.data()['lat'] as num).toDouble(),
            lng: (d.data()['lng'] as num).toDouble(),
          ),
    ];
    return list.isEmpty ? sampleMarkets : list;
  } catch (_) {
    return sampleMarkets;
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
    final firebaseReady = AppScope.of(context).firebaseReady;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) throw Exception('location-off');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) throw Exception('denied');
      // Low accuracy is enough to find markets and uses less battery. The position is never stored.
      final pos = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.low));
      final markets = await loadMarkets(firebaseReady);
      setState(() => _nearby = nearestMarkets(pos.latitude, pos.longitude, markets, radiusKm: 100));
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
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text(l.locationWhy, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: _loading ? null : _locate,
        icon: _loading ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.my_location),
        label: Text(l.useMyLocation),
      ),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(l.errGeneric)),
      if (nearby != null) for (final n in nearby) _MarketTile(market: n.market, distanceKm: n.distanceKm),
    ]);
  }
}

class _SearchTab extends StatefulWidget {
  const _SearchTab();

  @override
  State<_SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<_SearchTab> {
  String _q = '';
  late final Future<List<MarketPoint>> _markets = loadMarkets(AppScope.of(context).firebaseReady);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FutureBuilder<List<MarketPoint>>(
      future: _markets,
      builder: (context, snap) {
        final list = (snap.data ?? const <MarketPoint>[])
            .where((m) => _q.isEmpty || '${m.name} ${m.district} ${m.state}'.toLowerCase().contains(_q))
            .take(50)
            .toList();
        return ListView(padding: const EdgeInsets.all(16), children: [
          TextField(decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l.searchMarkets), onChanged: (v) => setState(() => _q = v.toLowerCase())),
          const SizedBox(height: 8),
          for (final m in list) _MarketTile(market: m),
        ]);
      },
    );
  }
}

class _MarketTile extends StatelessWidget {
  const _MarketTile({required this.market, this.distanceKm});
  final MarketPoint market;
  final double? distanceKm;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final firebaseReady = AppScope.of(context).firebaseReady;
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.storefront_outlined),
        title: Text(market.name),
        subtitle: Text([market.district, if (distanceKm != null) l.kmAway(distanceKm!.toStringAsFixed(1))].join(' · ')),
        children: [
          if (!firebaseReady)
            Padding(padding: const EdgeInsets.all(12), child: Text(l.firebaseNotConfigured))
          else
            FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              future: _latest(market.id),
              builder: (context, snap) {
                final items = ((snap.data?.data()?['items'] as List?) ?? const []).map((e) => (e as Map).cast<String, dynamic>()).toList();
                if (snap.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator());
                if (items.isEmpty) return Padding(padding: const EdgeInsets.all(12), child: Text(l.noPricesYet));
                return Column(children: [
                  for (final i in items)
                    ListTile(
                      dense: true,
                      title: Text('${i['commodity']} ${i['variety'] ?? ''}'.trim()),
                      subtitle: Text('${l.minPrice} ${formatPaise((i['minPaise'] as num).toInt())} · ${l.maxPrice} ${formatPaise((i['maxPaise'] as num).toInt())}'),
                      trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(formatPaise((i['modalPaise'] as num).toInt()), style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text(l.perQuintal, style: Theme.of(context).textTheme.labelSmall),
                      ]),
                    ),
                  Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(l.ratesUpdated(formatDay(snap.data!.reference.parent.parent!.id, Localizations.localeOf(context).languageCode)))),
                ]);
              },
            ),
        ],
      ),
    );
  }

  /// Today's prices, or the most recent day in the last week.
  static Future<DocumentSnapshot<Map<String, dynamic>>> _latest(String marketId) async {
    DocumentSnapshot<Map<String, dynamic>>? last;
    for (var i = 0; i < 7; i++) {
      final day = istDayKey(DateTime.now().subtract(Duration(days: i)));
      last = await Repo.db.doc('prices/$day/markets/$marketId').get();
      if (last.exists) return last;
    }
    return last!;
  }
}
