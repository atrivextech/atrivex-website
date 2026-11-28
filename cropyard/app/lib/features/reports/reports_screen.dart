import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/common.dart';
import 'excel_tools.dart';

/// Outstanding by farmer (highest first) and Excel exports.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return NeedsMandi(builder: (context, session) {
      final canExport = session.can('exportData');
      return StreamBuilder<List<Farmer>>(
        stream: session.repo!.farmers(includeArchived: true),
        builder: (context, snap) {
          final list = [...?snap.data]..sort((a, b) => b.balancePaise.compareTo(a.balancePaise));
          final total = list.fold<int>(0, (s, f) => s + f.balancePaise);
          return ListView(children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                FilledButton.tonalIcon(onPressed: canExport ? () => exportFarmers(context, session) : null, icon: const Icon(Icons.table_view), label: Text(l.exportExcel)),
                OutlinedButton.icon(onPressed: canExport ? () => exportLedger(context, session) : null, icon: const Icon(Icons.download), label: Text(l.exportLedger)),
              ]),
            ),
            ListTile(title: Text(l.outstandingReport, style: Theme.of(context).textTheme.titleMedium), trailing: MoneyText(total)),
            const Divider(height: 1),
            for (final f in list.where((f) => f.balancePaise != 0))
              ListTile(title: Text(f.name), subtitle: Text(f.village), trailing: MoneyText(f.balancePaise), onTap: () => context.push('/farmers/${f.id}')),
          ]);
        },
      );
    });
  }
}
