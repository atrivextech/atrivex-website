import 'package:material_ui/material_ui.dart';

import '../../core/format/money.dart';
import '../../core/session/session.dart';
import '../../data/outbox.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/common.dart';

/// Advance / repayment / interest / adjustment. Goes through the offline outbox:
/// posted now if online, otherwise queued and shown as pending.
Future<void> showEntrySheet(BuildContext context, Session session, {required String farmerId, required String type}) async {
  final l = AppLocalizations.of(context);
  final form = GlobalKey<FormState>();
  final amount = TextEditingController();
  final note = TextEditingController();
  var mode = type == 'ADVANCE' || type == 'REPAYMENT' ? 'cash' : 'bank';
  var direction = 'debit';
  final title = entryTypeLabel(l, type);

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) => Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(c).viewInsets.bottom + 16),
        child: Form(
          key: form,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, style: Theme.of(c).textTheme.titleLarge),
            const SizedBox(height: 12),
            MoneyField(controller: amount, label: l.amount, autofocus: true),
            const SizedBox(height: 12),
            if (type == 'ADJUSTMENT')
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'debit', label: Text(l.debit, textAlign: TextAlign.center)),
                  ButtonSegment(value: 'credit', label: Text(l.credit, textAlign: TextAlign.center)),
                ],
                selected: {direction},
                onSelectionChanged: (s) => setState(() => direction = s.first),
              )
            else
              Wrap(spacing: 8, children: [
                for (final m in ['cash', 'bank', 'upi'])
                  ChoiceChip(label: Text(modeLabel(l, m)), selected: mode == m, onSelected: (_) => setState(() => mode = m)),
              ]),
            const SizedBox(height: 12),
            TextFormField(controller: note, decoration: InputDecoration(labelText: l.note)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () async {
                if (!form.currentState!.validate()) return;
                final ok = await runGuarded(c, () => Outbox.instance.post({
                      'mandiId': session.mandiId,
                      'farmerId': farmerId,
                      'type': type,
                      if (type == 'ADJUSTMENT') 'direction': direction,
                      'amountPaise': parseRupeesToPaise(amount.text),
                      'mode': mode,
                      'note': note.text.trim(),
                    }));
                if (ok != null && c.mounted) {
                  if (!ok) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(l.offlinePending(Outbox.instance.items.length))));
                  Navigator.pop(c);
                }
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
