import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/session/session.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/common.dart';

class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key});

  static String category(AppLocalizations l, String? c) => switch (c) {
        'labour' => l.catLabour,
        'rent' => l.catRent,
        'transport' => l.catTransport,
        _ => l.catOther,
      };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return NeedsMandi(builder: (context, session) {
      return Scaffold(
        body: StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
          stream: session.repo!.list('expenses', orderBy: 'dayKey'),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            if (snap.data!.isEmpty) return EmptyState(text: l.empty, icon: Icons.account_balance_wallet_outlined);
            final total = snap.data!.fold<int>(0, (s, d) => s + ((d.data()['amountPaise'] as num?)?.toInt() ?? 0));
            return ListView(children: [
              ListTile(title: Text(l.total), trailing: MoneyText(total, colorize: false)),
              const Divider(height: 1),
              for (final d in snap.data!)
                ListTile(
                  title: Text(category(l, d.data()['category'] as String?)),
                  subtitle: Text('${formatDay(d.data()['dayKey'] as String?, locale)} · ${modeLabel(l, '${d.data()['mode']}')} ${d.data()['note'] ?? ''}'),
                  trailing: Text(formatPaise((d.data()['amountPaise'] as num?)?.toInt() ?? 0)),
                ),
            ]);
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _add(context, session),
          icon: const Icon(Icons.add),
          label: Text(l.addExpense),
        ),
      );
    });
  }

  Future<void> _add(BuildContext context, Session session) async {
    final l = AppLocalizations.of(context);
    final form = GlobalKey<FormState>();
    final amount = TextEditingController();
    final note = TextEditingController();
    var cat = 'labour';
    var mode = 'cash';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, setState) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(c).viewInsets.bottom + 16),
          child: Form(
            key: form,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(l.addExpense, style: Theme.of(c).textTheme.titleLarge),
              Wrap(spacing: 8, children: [
                for (final k in ['labour', 'rent', 'transport', 'other'])
                  ChoiceChip(label: Text(category(l, k)), selected: cat == k, onSelected: (_) => setState(() => cat = k)),
              ]),
              MoneyField(controller: amount, label: l.amount, autofocus: true),
              Wrap(spacing: 8, children: [
                for (final m in ['cash', 'bank', 'upi']) ChoiceChip(label: Text(modeLabel(l, m)), selected: mode == m, onSelected: (_) => setState(() => mode = m)),
              ]),
              TextFormField(controller: note, decoration: InputDecoration(labelText: l.note)),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () async {
                  if (!form.currentState!.validate()) return;
                  await runGuarded(c, () => session.repo!.add('expenses', {
                        'category': cat,
                        'amountPaise': parseRupeesToPaise(amount.text),
                        'mode': mode,
                        'note': note.text.trim(),
                        'dayKey': istDayKey(),
                      }, uid: session.uid));
                  if (c.mounted) Navigator.pop(c);
                },
                child: Text(l.save),
              ),
            ]),
          ),
        ),
      ),
    );
    amount.dispose();
    note.dispose();
  }
}
