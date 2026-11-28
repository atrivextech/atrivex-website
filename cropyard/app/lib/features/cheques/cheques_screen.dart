import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/session/session.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/common.dart';

/// Security cheques and promissory notes taken from farmers, with their status.
class ChequesScreen extends StatelessWidget {
  const ChequesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return NeedsMandi(builder: (context, session) {
      return Scaffold(
        body: StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
          stream: session.repo!.list('cheques', orderBy: 'date'),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            if (snap.data!.isEmpty) return EmptyState(text: l.empty, icon: Icons.payments_outlined);
            return ListView(children: [
              for (final d in snap.data!)
                ListTile(
                  leading: Icon(d['kind'] == 'promissory' ? Icons.description_outlined : Icons.payments_outlined),
                  title: Text('${d.data()['farmerName'] ?? ''} · ${formatPaise((d.data()['amountPaise'] as num?)?.toInt() ?? 0)}'),
                  subtitle: Text('${d.data()['number'] ?? ''} · ${d.data()['bank'] ?? ''} · ${formatDay(d.data()['date'] as String?, locale)}'),
                  trailing: Text(_status(l, d.data()['status'] as String?)),
                  onTap: () => showChequeForm(context, session, doc: d),
                ),
            ]);
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => showChequeForm(context, session),
          icon: const Icon(Icons.add),
          label: Text(l.addCheque),
        ),
      );
    });
  }

  static String _status(AppLocalizations l, String? s) => switch (s) {
        'cleared' => l.statusCleared,
        'bounced' => l.statusBounced,
        'returned' => l.statusReturned,
        _ => l.statusPendingCheque,
      };
}

Future<void> showChequeForm(BuildContext context, Session session, {QueryDocumentSnapshot<Map<String, dynamic>>? doc}) async {
  final l = AppLocalizations.of(context);
  final d = doc?.data() ?? {};
  final form = GlobalKey<FormState>();
  final number = TextEditingController(text: d['number'] as String? ?? '');
  final bank = TextEditingController(text: d['bank'] as String? ?? '');
  final amount = TextEditingController(text: d['amountPaise'] == null ? '' : '${(d['amountPaise'] as num) / 100}');
  var kind = d['kind'] as String? ?? 'cheque';
  var status = d['status'] as String? ?? 'pending';
  String? date = d['date'] as String?;
  String? farmerId = d['farmerId'] as String?;
  String? farmerName = d['farmerName'] as String?;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (c) => StatefulBuilder(builder: (c, setState) {
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(c).viewInsets.bottom + 16),
        child: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(l.addCheque, style: Theme.of(c).textTheme.titleLarge),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline),
                title: Text(farmerName ?? l.chooseFarmer),
                onTap: () async {
                  final f = await pickFarmer(c);
                  if (f != null) setState(() => (farmerId, farmerName) = (f.id, f.name));
                },
              ),
              SegmentedButton<String>(
                segments: [ButtonSegment(value: 'cheque', label: Text(l.kindCheque)), ButtonSegment(value: 'promissory', label: Text(l.kindPromissory))],
                selected: {kind},
                onSelectionChanged: (s) => setState(() => kind = s.first),
              ),
              const SizedBox(height: 8),
              TextFormField(controller: number, decoration: InputDecoration(labelText: l.chequeNumber), validator: (v) => (v ?? '').isEmpty ? l.required : null),
              TextFormField(controller: bank, decoration: InputDecoration(labelText: l.bank)),
              MoneyField(controller: amount, label: l.amount),
              const SizedBox(height: 8),
              DayKeyField(label: l.date, value: date, onChanged: (v) => setState(() => date = v)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: status,
                decoration: InputDecoration(labelText: l.status),
                items: [
                  DropdownMenuItem(value: 'pending', child: Text(l.statusPendingCheque)),
                  DropdownMenuItem(value: 'cleared', child: Text(l.statusCleared)),
                  DropdownMenuItem(value: 'bounced', child: Text(l.statusBounced)),
                  DropdownMenuItem(value: 'returned', child: Text(l.statusReturned)),
                ],
                onChanged: (v) => status = v!,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () async {
                  if (!form.currentState!.validate() || farmerId == null) return;
                  final data = {
                    'farmerId': farmerId,
                    'farmerName': farmerName,
                    'kind': kind,
                    'number': number.text.trim(),
                    'bank': bank.text.trim(),
                    'amountPaise': parseRupeesToPaise(amount.text),
                    'date': date ?? istDayKey(),
                    'status': status,
                  };
                  await runGuarded(c, () => doc == null
                      ? session.repo!.add('cheques', data, uid: session.uid)
                      : session.repo!.update('cheques', doc.id, data, uid: session.uid));
                  if (c.mounted) Navigator.pop(c);
                },
                child: Text(l.save),
              ),
            ]),
          ),
        ),
      );
    }),
  );
  for (final ctl in [number, bank, amount]) {
    ctl.dispose();
  }
}
