import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/plans.dart';
import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/session/session.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../data/outbox.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/common.dart';
import 'entry_sheet.dart';

class FarmerDetailScreen extends StatefulWidget {
  const FarmerDetailScreen({super.key, required this.farmerId});
  final String farmerId;

  @override
  State<FarmerDetailScreen> createState() => _FarmerDetailScreenState();
}

class _FarmerDetailScreenState extends State<FarmerDetailScreen> {
  Future<Statement>? _statement;

  void _reload(Session session) {
    setState(() {
      _statement = Api.instance.farmerStatement(session.mandiId!, widget.farmerId).then(Statement.new);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return NeedsMandi(builder: (context, session) {
      _statement ??= Api.instance.farmerStatement(session.mandiId!, widget.farmerId).then(Statement.new);
      return StreamBuilder<Farmer>(
        stream: session.repo!.farmer(widget.farmerId),
        builder: (context, snap) {
          final f = snap.data;
          if (f == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
          return Scaffold(
            appBar: AppBar(title: Text(f.name), actions: [
              IconButton(icon: const Icon(Icons.call_outlined), onPressed: () => launchUrl(Uri.parse('tel:${f.phone}'))),
              PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'archive' || v == 'reactivate') {
                    await runGuarded(context, () => Api.instance.setFarmerStatus(session.mandiId!, f.id, v == 'archive' ? 'archived' : 'active'));
                  } else if (v == 'adjust') {
                    await showEntrySheet(context, session, farmerId: f.id, type: 'ADJUSTMENT');
                    if (mounted) _reload(session);
                  } else if (v == 'interest') {
                    await showEntrySheet(context, session, farmerId: f.id, type: 'INTEREST');
                    if (mounted) _reload(session);
                  }
                },
                itemBuilder: (c) => [
                  if (session.can('editInterest')) PopupMenuItem(value: 'interest', child: Text(l.interest)),
                  if (session.can('editInterest')) PopupMenuItem(value: 'adjust', child: Text(l.adjustment)),
                  PopupMenuItem(value: f.active ? 'archive' : 'reactivate', child: Text(f.active ? l.archive : l.reactivate)),
                ],
              ),
            ]),
            body: RefreshIndicator(
              onRefresh: () async => _reload(session),
              child: ListView(padding: const EdgeInsets.all(16), children: [
                _BalanceCard(farmer: f, statement: _statement),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton.icon(
                    onPressed: session.readOnly ? null : () async {
                      await showEntrySheet(context, session, farmerId: f.id, type: 'ADVANCE');
                      if (mounted) _reload(session);
                    },
                    icon: const Icon(Icons.north_east),
                    label: Text(l.advance),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: session.readOnly ? null : () async {
                      await showEntrySheet(context, session, farmerId: f.id, type: 'REPAYMENT');
                      if (mounted) _reload(session);
                    },
                    icon: const Icon(Icons.south_west),
                    label: Text(l.repayment),
                  ),
                  OutlinedButton.icon(
                    onPressed: session.readOnly ? null : () => context.push('/delivery/new?farmerId=${f.id}'),
                    icon: const Icon(Icons.scale_outlined),
                    label: Text(l.newDelivery),
                  ),
                ]),
                _PendingOutbox(mandiId: session.mandiId!, farmerId: f.id),
                const SizedBox(height: 16),
                Text(l.statement, style: Theme.of(context).textTheme.titleMedium),
                FutureBuilder<Statement>(
                  future: _statement,
                  builder: (context, s) {
                    if (s.hasError) return Padding(padding: const EdgeInsets.all(16), child: Text(Api.message(l, s.error!)));
                    if (!s.hasData) return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
                    final entries = s.data!.entries.reversed.toList();
                    if (entries.isEmpty) return EmptyState(text: l.noEntries);
                    return Column(children: [for (final e in entries) _EntryTile(entry: e, session: session, onChanged: () => _reload(session))]);
                  },
                ),
                const SizedBox(height: 16),
                _IdCards(farmer: f, session: session),
              ]),
            ),
          );
        },
      );
    });
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.farmer, required this.statement});
  final Farmer farmer;
  final Future<Statement>? statement;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(farmer.balancePaise >= 0 ? l.farmerOwes : l.mandiOwes, style: theme.textTheme.labelLarge),
          MoneyText(farmer.balancePaise, style: theme.textTheme.headlineMedium),
          Text([farmer.village, farmer.phone].where((e) => e.isNotEmpty).join(' · '), style: theme.textTheme.bodySmall),
          FutureBuilder<Statement>(
            future: statement,
            builder: (context, s) {
              final i = s.data?.interest;
              if (i == null || (i.accruedInterestPaise == 0 && i.postedInterestPaise == 0)) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(children: [
                  _row(l.principal, formatPaise(i.principalPaise)),
                  _row(l.interestTillToday, formatPaise(i.accruedInterestPaise + i.postedInterestPaise)),
                  const Divider(),
                  _row(l.payoff, formatPaise(i.payoffPaise), bold: true),
                ]),
              );
            },
          ),
        ]),
      ),
    );
  }

  Widget _row(String a, String b, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [Expanded(child: Text(a)), Text(b, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w500))]),
      );
}

class _PendingOutbox extends StatelessWidget {
  const _PendingOutbox({required this.mandiId, required this.farmerId});
  final String mandiId;
  final String farmerId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: Outbox.instance,
      builder: (context, _) {
        final pending = Outbox.instance.forFarmer(mandiId, farmerId);
        if (pending.isEmpty) return const SizedBox.shrink();
        return Card(
          color: Theme.of(context).colorScheme.tertiaryContainer,
          child: ListTile(
            leading: const Icon(Icons.cloud_upload_outlined),
            title: Text(l.offlinePending(pending.length)),
            trailing: TextButton(onPressed: Outbox.instance.flush, child: Text(l.retry)),
          ),
        );
      },
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry, required this.session, required this.onChanged});
  final LedgerEntry entry;
  final Session session;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final ackText = switch (entry.ack) {
      'pending' => l.entryPending,
      'confirmed' => l.entryConfirmed,
      'disputed' => l.entryDisputed,
      _ => null,
    };
    final sign = entry.isDebit ? '+' : '−';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(entry.isDebit ? Icons.north_east : Icons.south_west, color: entry.isDebit ? Theme.of(context).colorScheme.error : const Color(0xFF1B7F3B)),
      title: Text('${entryTypeLabel(l, entry.type)} · ${modeLabel(l, entry.mode)}', style: TextStyle(decoration: entry.reversed ? TextDecoration.lineThrough : null)),
      subtitle: Text([
        formatDay(entry.dayKey, locale),
        ?entry.note,
        ?ackText,
        if (entry.reversed) l.reversed,
      ].join(' · ')),
      trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text('$sign${formatPaise(entry.amountPaise)}', style: const TextStyle(fontWeight: FontWeight.w700)),
        Text(formatPaise(entry.balanceAfterPaise.abs()), style: Theme.of(context).textTheme.bodySmall),
      ]),
      onLongPress: entry.reversed || entry.type == 'REVERSAL' || session.readOnly
          ? null
          : () async {
              if (!await confirmDialog(context, l.reverseConfirm, okLabel: l.reverse)) return;
              if (!context.mounted) return;
              await runGuarded(context, () => Api.instance.postLedgerEntry({
                    'mandiId': session.mandiId,
                    'farmerId': entry.data['farmerId'] ?? '',
                    'type': 'REVERSAL',
                    'refEntryId': entry.id,
                    'mode': entry.mode,
                    'clientEntryId': Api.newId(),
                  }));
              onChanged();
            },
    );
  }
}

/// Masked ID cards: last 4 digits + a compressed photo, visible only with the viewIds permission.
class _IdCards extends StatelessWidget {
  const _IdCards({required this.farmer, required this.session});
  final Farmer farmer;
  final Session session;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (!session.can('viewIds')) return const SizedBox.shrink();
    final limit = plans[session.subscription.value.effective(DateTime.now()).plan]!.limits.idDocsPerFarmer;
    final canAdd = limit == null || farmer.ids.length < limit;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(l.idCards, style: Theme.of(context).textTheme.titleMedium)),
            if (canAdd) TextButton.icon(onPressed: () => _add(context), icon: const Icon(Icons.add_a_photo_outlined), label: Text(l.addIdCard)),
          ]),
          if (!canAdd && limit == 0) Text(l.upgradeToUnlock(l.basicOrAbove)),
          for (final id in farmer.ids)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.badge_outlined),
              title: Text('${id['type']} •••• ${id['last4'] ?? ''}'),
            ),
        ]),
      ),
    );
  }

  Future<void> _add(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final type = ValueNotifier<String>('voter');
    final last4 = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.addIdCard),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          ValueListenableBuilder<String>(
            valueListenable: type,
            builder: (c, v, _) => DropdownButtonFormField<String>(
              initialValue: v,
              decoration: InputDecoration(labelText: l.idType),
              items: const [
                DropdownMenuItem(value: 'aadhaar_masked', child: Text('Aadhaar (masked)')),
                DropdownMenuItem(value: 'voter', child: Text('Voter ID')),
                DropdownMenuItem(value: 'ration', child: Text('Ration card')),
                DropdownMenuItem(value: 'pan', child: Text('PAN')),
              ],
              onChanged: (x) => type.value = x!,
            ),
          ),
          TextField(controller: last4, maxLength: 4, keyboardType: TextInputType.text, decoration: InputDecoration(labelText: l.last4)),
          Text(l.aadhaarHint, style: Theme.of(c).textTheme.bodySmall),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.takePhoto)),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final shot = await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 1600, imageQuality: 80);
    if (shot == null || !context.mounted) return;
    await runGuarded(context, () async {
      final bytes = await FlutterImageCompress.compressWithList(await shot.readAsBytes(), minWidth: 1000, minHeight: 700, quality: 55);
      final path = 'mandis/${session.mandiId}/farmers/${farmer.id}/ids/${Api.newId()}.jpg';
      await FirebaseStorage.instance.ref(path).putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      await session.repo!.updateFarmer(farmer.id, {
        'ids': [
          ...farmer.ids,
          {'type': type.value, 'last4': last4.text.trim(), 'storagePath': path, 'addedAt': istDayKey()},
        ],
      }, uid: session.uid);
    }, success: l.save);
    last4.dispose();
    type.dispose();
  }
}
