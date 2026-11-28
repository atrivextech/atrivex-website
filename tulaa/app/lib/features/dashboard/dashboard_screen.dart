import 'package:material_ui/material_ui.dart';

import '../../core/format/money.dart';
import '../../core/scope/app_scope.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/plan_banner.dart';

/// Owner's home: outstanding, today's advances, hearings and cheques due.
/// Figures are placeholders until the Firestore repositories are wired in (Phase 1).
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scope = AppScope.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.appName)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l.tagline, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 12),
          if (!scope.firebaseReady)
            Card(
              child: ListTile(leading: const Icon(Icons.cloud_off_outlined), title: Text(l.firebaseNotConfigured)),
            ),
          const PlanBanner(),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.35,
            children: [
              _StatCard(icon: Icons.account_balance_outlined, label: l.dashboardOutstanding, value: formatPaise(0)),
              _StatCard(icon: Icons.north_east, label: l.dashboardTodayAdvances, value: formatPaise(0)),
              _StatCard(icon: Icons.gavel_outlined, label: l.dashboardHearingsThisWeek, value: '0'),
              _StatCard(icon: Icons.payments_outlined, label: l.dashboardChequesDue, value: '0'),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const Spacer(),
            Text(value, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
            Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
