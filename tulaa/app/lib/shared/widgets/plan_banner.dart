import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/plans.dart';
import '../../core/scope/app_scope.dart';
import '../../l10n/generated/app_localizations.dart';

/// Shows trial days left, or the read-only notice after a plan ends. Hidden otherwise.
class PlanBanner extends StatelessWidget {
  const PlanBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return ValueListenableBuilder<SubscriptionState>(
      valueListenable: AppScope.of(context).subscription,
      builder: (context, sub, _) {
        final now = DateTime.now();
        final mode = sub.effective(now).mode;
        final trial = sub.trialDaysLeft(now);
        final String? text = mode == AccessMode.readOnly
            ? l.readOnlyBanner
            : (trial != null ? l.trialDaysLeft(trial) : null);
        if (text == null) return const SizedBox.shrink();
        final warn = mode == AccessMode.readOnly;
        return Card(
          color: warn ? scheme.errorContainer : scheme.secondaryContainer,
          child: ListTile(
            leading: Icon(warn ? Icons.lock_outline : Icons.workspace_premium_outlined),
            title: Text(text),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/activate'),
          ),
        );
      },
    );
  }
}

/// Shown in place of a module that the current plan doesn't include.
class LockedFeature extends StatelessWidget {
  const LockedFeature({super.key, required this.feature});

  final Feature feature;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final plan = minimumPlanFor(feature) == PlanId.basic ? l.basicOrAbove : l.premiumOnly;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 48),
            const SizedBox(height: 12),
            Text(l.upgradeToUnlock(plan), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => context.push('/activate'), child: Text(l.activatePlan)),
          ],
        ),
      ),
    );
  }
}
