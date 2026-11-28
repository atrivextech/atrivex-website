import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../data/models.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/common.dart';

/// Day book: every ledger entry posted today, with totals by type.
class DayBookScreen extends StatelessWidget {
  const DayBookScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return NeedsMandi(builder: (context, session) {
      return StreamBuilder<List<LedgerEntry>>(
        stream: session.repo!.todayEntries(istDayKey()),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final list = snap.data!;
          if (list.isEmpty) return EmptyState(text: l.noEntries, icon: Icons.menu_book_outlined);
          final totals = <String, int>{};
          for (final e in list) {
            totals[e.type] = (totals[e.type] ?? 0) + e.amountPaise;
          }
          return ListView(children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in totals.entries) Chip(label: Text('${entryTypeLabel(l, t.key)}: ${formatPaise(t.value)}')),
            ]),
            for (final e in list)
              ListTile(
                leading: Icon(e.isDebit ? Icons.north_east : Icons.south_west),
                title: Text('${entryTypeLabel(l, e.type)} · ${modeLabel(l, e.mode)}'),
                subtitle: Text(e.note ?? ''),
                trailing: Text(formatPaise(e.amountPaise), style: const TextStyle(fontWeight: FontWeight.w700)),
                onTap: () => context.push('/farmers/${e.data['farmerId']}'),
              ),
          ]);
        },
      );
    });
  }
}
