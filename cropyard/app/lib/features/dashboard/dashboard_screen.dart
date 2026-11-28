import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/scope/app_scope.dart';
import '../../data/outbox.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/plan_banner.dart';

/// Owner's home: outstanding, today's advances, hearings this week, cheques due, quick actions.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final session = AppScope.of(context).session;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: ListenableBuilder(listenable: session, builder: (context, _) => Text(session.mandi?.name ?? l.appName)),
        actions: [IconButton(icon: const Icon(Icons.settings_outlined), onPressed: () => context.push('/settings'))],
      ),
      body: ListenableBuilder(
        listenable: session,
        builder: (context, _) {
          final repo = session.repo;
          final today = istDayKey();
          final weekEnd = istDayKey(DateTime.now().add(const Duration(days: 7)));
          return ListView(padding: const EdgeInsets.all(16), children: [
            Text(l.tagline, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 12),
            if (!session.firebaseReady) Card(child: ListTile(leading: const Icon(Icons.cloud_off_outlined), title: Text(l.firebaseNotConfigured))),
            const PlanBanner(),
            ListenableBuilder(
              listenable: Outbox.instance,
              builder: (context, _) => Outbox.instance.items.isEmpty
                  ? const SizedBox.shrink()
                  : Card(child: ListTile(leading: const Icon(Icons.cloud_upload_outlined), title: Text(l.offlinePending(Outbox.instance.items.length)), trailing: TextButton(onPressed: Outbox.instance.flush, child: Text(l.retry)))),
            ),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.15,
              children: [
                _StatCard(
                  icon: Icons.account_balance_outlined,
                  label: l.dashboardOutstanding,
                  stream: repo?.farmers().map((fs) => formatPaise(fs.fold<int>(0, (s, f) => s + (f.balancePaise > 0 ? f.balancePaise : 0)))),
                  onTap: () => context.push('/module/reports'),
                ),
                _StatCard(
                  icon: Icons.north_east,
                  label: l.dashboardTodayAdvances,
                  stream: repo?.todayEntries(today).map((es) => formatPaise(es.where((e) => e.type == 'ADVANCE' && !e.reversed).fold<int>(0, (s, e) => s + e.amountPaise))),
                  onTap: () => context.push('/module/ledger'),
                ),
                _StatCard(
                  icon: Icons.gavel_outlined,
                  label: l.dashboardHearingsThisWeek,
                  stream: session.can('viewCases')
                      ? repo?.col('courtCases').where('status', isEqualTo: 'open').where('nextHearingDate', isGreaterThanOrEqualTo: today).where('nextHearingDate', isLessThanOrEqualTo: weekEnd).snapshots().map((s) => '${s.size}')
                      : null,
                  onTap: () => context.push('/module/courtCases'),
                ),
                _StatCard(
                  icon: Icons.payments_outlined,
                  label: l.dashboardChequesDue,
                  stream: repo?.col('cheques').where('status', isEqualTo: 'pending').where('date', isLessThanOrEqualTo: weekEnd).snapshots().map((s) => '${s.size}'),
                  onTap: () => context.push('/module/cheques'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.icon(onPressed: () => context.push('/delivery/new'), icon: const Icon(Icons.scale_outlined), label: Text(l.newDelivery)),
              FilledButton.tonalIcon(onPressed: () => context.push('/module/dayClose'), icon: const Icon(Icons.point_of_sale_outlined), label: Text(l.cashRegister)),
            ]),
          ]);
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.icon, required this.label, required this.stream, required this.onTap});

  final IconData icon;
  final String label;
  final Stream<String>? stream;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: theme.colorScheme.primary),
            const Spacer(),
            StreamBuilder<String>(
              stream: stream,
              builder: (context, snap) => FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(snap.data ?? (stream == null ? '—' : '…'), style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              ),
            ),
            Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
          ]),
        ),
      ),
    );
  }
}
