import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/scope/app_scope.dart';
import '../../core/session/session.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../data/repo.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/common.dart';
import '../market_rates/market_rates_screen.dart';

/// The farmer's own app (always free): balance and statement from each mandi, confirm or question
/// advances, rates sent by their mandi, and nearby market rates.
class FarmerHomeScreen extends StatelessWidget {
  const FarmerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final session = AppScope.of(context).session;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.appName),
          actions: [IconButton(icon: const Icon(Icons.settings_outlined), onPressed: () => context.push('/settings'))],
          bottom: TabBar(tabs: [Tab(text: l.myAccounts), Tab(text: l.marketRates)]),
        ),
        body: TabBarView(children: [
          ListenableBuilder(
            listenable: session,
            builder: (context, _) => ListView(padding: const EdgeInsets.all(12), children: [
              for (final link in session.farmerLinks) _AccountCard(link: link, session: session),
            ]),
          ),
          const MarketRatesBody(),
        ]),
      ),
    );
  }
}

class _AccountCard extends StatefulWidget {
  const _AccountCard({required this.link, required this.session});
  final FarmerLink link;
  final Session session;

  @override
  State<_AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends State<_AccountCard> {
  late Future<Statement> _st = _load();
  Future<Statement> _load() => Api.instance.farmerStatement(widget.link.mandiId, widget.link.farmerId).then(Statement.new);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: FutureBuilder<Statement>(
          future: _st,
          builder: (context, snap) {
            if (snap.hasError) return Text(Api.message(l, snap.error!));
            if (!snap.hasData) return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
            final s = snap.data!;
            final balance = (s.data['farmer'] as Map?)?['balancePaise'] as num? ?? 0;
            final pending = s.entries.where((e) => e.ack == 'pending').toList();
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.link.mandiName, style: Theme.of(context).textTheme.titleLarge),
              Text(balance >= 0 ? l.farmerOwes : l.mandiOwes),
              MoneyText(balance.toInt(), style: Theme.of(context).textTheme.headlineSmall),
              if (s.interest.accruedInterestPaise > 0) Text('${l.interestTillToday}: ${formatPaise(s.interest.accruedInterestPaise)} · ${l.payoff}: ${formatPaise(s.interest.payoffPaise)}'),
              for (final e in pending)
                Card(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${entryTypeLabel(l, e.type)} ${formatPaise(e.amountPaise)} · ${formatDay(e.dayKey, locale)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      Row(children: [
                        FilledButton(onPressed: () => _respond(e, 'confirmed'), child: Text(l.confirm)),
                        const SizedBox(width: 8),
                        OutlinedButton(onPressed: () => _respond(e, 'disputed'), child: Text(l.dispute)),
                      ]),
                    ]),
                  ),
                ),
              _MandiRates(mandiId: widget.link.mandiId),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(l.statement),
                children: [
                  for (final e in s.entries.reversed)
                    ListTile(
                      dense: true,
                      title: Text('${entryTypeLabel(l, e.type)} · ${formatDay(e.dayKey, locale)}'),
                      trailing: Text('${e.isDebit ? '+' : '−'}${formatPaise(e.amountPaise)}'),
                    ),
                ],
              ),
            ]);
          },
        ),
      ),
    );
  }

  Future<void> _respond(LedgerEntry e, String decision) async {
    final l = AppLocalizations.of(context);
    String? note;
    if (decision == 'disputed') {
      final ctl = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(l.disputeReason),
          content: TextField(controller: ctl, maxLines: 3),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.save)),
          ],
        ),
      );
      note = ctl.text;
      ctl.dispose();
      if (ok != true) return;
    }
    if (!mounted) return;
    await runGuarded(context, () => Api.instance.respondToEntry(widget.link.mandiId, e.id, decision, note: note));
    setState(() => _st = _load());
  }
}

class _MandiRates extends StatelessWidget {
  const _MandiRates({required this.mandiId});
  final String mandiId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Repo.db.collection('mandis/$mandiId/rateBroadcasts').orderBy('createdAt', descending: true).limit(3).snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? const [];
        if (docs.isEmpty) return const SizedBox.shrink();
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 8),
          Text(l.mandiRates, style: Theme.of(context).textTheme.titleSmall),
          for (final d in docs)
            Text('${d.data()['cropName'] ?? ''} ${d.data()['gradeName'] ?? ''}: ${formatPaise((d.data()['ratePerQuintalPaise'] as num?)?.toInt() ?? 0)} / qtl'),
        ]);
      },
    );
  }
}
