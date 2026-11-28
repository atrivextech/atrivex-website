import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/dates.dart';
import '../../data/models.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/common.dart';

/// All deliveries / settlement bills, newest first.
class DeliveriesScreen extends StatelessWidget {
  const DeliveriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return NeedsMandi(builder: (context, session) {
      return Scaffold(
        body: StreamBuilder<List<Delivery>>(
          stream: session.repo!.deliveries(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final list = snap.data!;
            if (list.isEmpty) return EmptyState(text: l.empty, icon: Icons.scale_outlined);
            return ListView.separated(
              itemCount: list.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final d = list[i];
                return ListTile(
                  leading: Icon(d.settled ? Icons.receipt_long : Icons.hourglass_empty),
                  title: Text(d.farmerName),
                  subtitle: Text('${formatDay(d.dayKey, locale)} · ${d.totalBags} ${l.bags} · ${formatKg(d.totalNetGrams)} ${l.kg}'),
                  trailing: d.settled ? MoneyText(d.netAmountPaise, colorize: false) : Text(l.pending),
                  onTap: () => context.push('/delivery/${d.id}'),
                );
              },
            );
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: session.readOnly ? null : () => context.push('/delivery/new'),
          icon: const Icon(Icons.add),
          label: Text(l.newDelivery),
        ),
      );
    });
  }
}
