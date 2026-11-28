import 'package:material_ui/material_ui.dart';

import '../../core/config/plans.dart';
import '../../core/scope/app_scope.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/plan_banner.dart';
import '../more/modules.dart';

/// Stand-in for modules that are not built yet. Already respects plan gating.
class ModulePlaceholderScreen extends StatelessWidget {
  const ModulePlaceholderScreen({super.key, required this.module});

  final AppModule module;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(module.title(l))),
      body: ValueListenableBuilder<SubscriptionState>(
        valueListenable: AppScope.of(context).subscription,
        builder: (context, sub, _) {
          final feature = module.feature;
          if (feature != null && !sub.has(feature, DateTime.now())) return LockedFeature(feature: feature);
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(module.icon, size: 56),
                const SizedBox(height: 12),
                Text(l.comingSoon, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          );
        },
      ),
    );
  }
}
