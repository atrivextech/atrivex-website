import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/session/session.dart';
import '../../data/api.dart';
import '../../data/crops.dart';
import '../../data/models.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/common.dart';

/// Premium: godown stock by crop and grade (filled by settled deliveries, reduced by sales).
class StockScreen extends StatelessWidget {
  const StockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return NeedsMandi(builder: (context, session) {
      return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
        stream: session.repo!.list('stock', orderBy: 'updatedAt'),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final items = snap.data!.where((d) => ((d.data()['netGrams'] as num?) ?? 0) > 0).toList();
          if (items.isEmpty) return EmptyState(text: l.stockEmpty, icon: Icons.warehouse_outlined);
          return ListView(children: [
            for (final d in items)
              FutureBuilder<CropTemplate>(
                future: Crops.load('${d.data()['cropId']}'),
                builder: (context, c) {
                  final grade = c.data?.grades.where((g) => g.id == d.data()['grade']).firstOrNull?.label(locale) ?? '${d.data()['grade']}';
                  return ListTile(
                    leading: const Icon(Icons.inventory_2_outlined),
                    title: Text('${c.data?.name(locale) ?? ''} · $grade'),
                    subtitle: Text('${d.data()['bags'] ?? 0} ${l.bags}'),
                    trailing: Text('${formatKg((d.data()['netGrams'] as num).toInt())} ${l.kg}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  );
                },
              ),
          ]);
        },
      );
    });
  }
}

/// Premium: buyers (wholesalers), sales from stock, and payments received.
class BuyersScreen extends StatelessWidget {
  const BuyersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return NeedsMandi(builder: (context, session) {
      return Scaffold(
        body: StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
          stream: session.repo!.list('buyers', orderBy: 'name', descending: false),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            if (snap.data!.isEmpty) return EmptyState(text: l.empty, icon: Icons.storefront_outlined);
            return ListView(children: [
              for (final b in snap.data!)
                ListTile(
                  leading: const Icon(Icons.storefront),
                  title: Text('${b.data()['name']}'),
                  subtitle: Text([b.data()['city'], b.data()['phone']].whereType<String>().join(' · ')),
                  trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(l.buyerOwes, style: Theme.of(context).textTheme.labelSmall),
                    MoneyText((b.data()['balancePaise'] as num?)?.toInt() ?? 0),
                  ]),
                  onTap: () => _actions(context, session, b),
                ),
            ]);
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _addBuyer(context, session),
          icon: const Icon(Icons.add),
          label: Text(l.addBuyer),
        ),
      );
    });
  }

  Future<void> _addBuyer(BuildContext context, Session session) async {
    final l = AppLocalizations.of(context);
    final name = TextEditingController();
    final phone = TextEditingController();
    final city = TextEditingController();
    final gstin = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.addBuyer),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: InputDecoration(labelText: l.name)),
          TextField(controller: phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: l.mobile)),
          TextField(controller: city, decoration: InputDecoration(labelText: l.village)),
          TextField(controller: gstin, decoration: InputDecoration(labelText: l.gstinOptional)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.save)),
        ],
      ),
    );
    if (ok == true && context.mounted && name.text.trim().isNotEmpty) {
      await runGuarded(context, () => Api.instance.upsertBuyer({
            'mandiId': session.mandiId,
            'name': name.text.trim(),
            'phone': phone.text.trim(),
            'city': city.text.trim(),
            'gstin': gstin.text.trim(),
          }));
    }
    for (final c in [name, phone, city, gstin]) {
      c.dispose();
    }
  }

  Future<void> _actions(BuildContext context, Session session, QueryDocumentSnapshot<Map<String, dynamic>> buyer) async {
    final l = AppLocalizations.of(context);
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.local_shipping_outlined), title: Text(l.recordSale), onTap: () => Navigator.pop(c, 'sale')),
          ListTile(leading: const Icon(Icons.payments_outlined), title: Text(l.recordPayment), onTap: () => Navigator.pop(c, 'pay')),
        ]),
      ),
    );
    if (!context.mounted) return;
    if (choice == 'sale') {
      await _sale(context, session, buyer.id);
    } else if (choice == 'pay') {
      await _payment(context, session, buyer.id);
    }
  }

  Future<void> _sale(BuildContext context, Session session, String buyerId) async {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final crop = await Crops.load(session.mandi?.crops.firstOrNull ?? 'arecanut');
    if (!context.mounted) return;
    var grade = crop.grades.first.id;
    final bags = TextEditingController();
    final kg = TextEditingController();
    final rate = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.recordSale),
        content: StatefulBuilder(
          builder: (c, setState) => Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              initialValue: grade,
              decoration: InputDecoration(labelText: l.grade),
              items: [for (final g in crop.grades) DropdownMenuItem(value: g.id, child: Text(g.label(locale)))],
              onChanged: (v) => setState(() => grade = v!),
            ),
            TextField(controller: bags, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l.bags)),
            TextField(controller: kg, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: l.netKg)),
            TextField(controller: rate, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: l.ratePerQuintal)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.save)),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await runGuarded(context, () => Api.instance.recordSale({
            'mandiId': session.mandiId,
            'buyerId': buyerId,
            'cropId': crop.id,
            'lines': [
              {'grade': grade, 'bags': int.tryParse(bags.text) ?? 0, 'netKg': double.tryParse(kg.text) ?? 0, 'ratePerQuintalPaise': parseRupeesToPaise(rate.text) ?? 0},
            ],
          }), success: l.save);
    }
    for (final c in [bags, kg, rate]) {
      c.dispose();
    }
  }

  Future<void> _payment(BuildContext context, Session session, String buyerId) async {
    final l = AppLocalizations.of(context);
    final amount = TextEditingController();
    var mode = 'bank';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.recordPayment),
        content: StatefulBuilder(
          builder: (c, setState) => Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: l.amount)),
            Wrap(spacing: 8, children: [
              for (final m in ['cash', 'bank', 'upi']) ChoiceChip(label: Text(modeLabel(l, m)), selected: mode == m, onSelected: (_) => setState(() => mode = m)),
            ]),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.save)),
        ],
      ),
    );
    final paise = parseRupeesToPaise(amount.text);
    if (ok == true && context.mounted && paise != null && paise > 0) {
      await runGuarded(context, () => Api.instance.recordBuyerPayment({'mandiId': session.mandiId, 'buyerId': buyerId, 'amountPaise': paise, 'mode': mode, 'note': istDayKey()}),
          success: l.save);
    }
    amount.dispose();
  }
}
