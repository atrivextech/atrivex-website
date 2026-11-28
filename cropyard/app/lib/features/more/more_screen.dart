import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/plans.dart';
import '../../core/locale/locale_controller.dart';
import '../../core/scope/app_scope.dart';
import '../../l10n/generated/app_localizations.dart';
import 'modules.dart';

/// All modules (with a lock badge when the plan doesn't include them), plan and language.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scope = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.navMore)),
      body: ValueListenableBuilder<SubscriptionState>(
        valueListenable: scope.subscription,
        builder: (context, sub, _) {
          final now = DateTime.now();
          return ListView(
            children: [
              for (final m in AppModule.values)
                ListTile(
                  leading: Icon(m.icon),
                  title: Text(m.title(l)),
                  trailing: m.feature != null && !sub.has(m.feature!, now)
                      ? Chip(
                          avatar: const Icon(Icons.lock_outline, size: 16),
                          label: Text(planName(l, minimumPlanFor(m.feature!))),
                          visualDensity: VisualDensity.compact,
                        )
                      : const Icon(Icons.chevron_right),
                  onTap: () => context.push('/module/${m.name}'),
                ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.workspace_premium_outlined),
                title: Text(l.activatePlan),
                subtitle: Text(planName(l, sub.effective(now).plan)),
                onTap: () => context.push('/activate'),
              ),
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: Text(l.settings),
                onTap: () => context.push('/settings'),
              ),
              ListTile(
                leading: const Icon(Icons.translate),
                title: Text(l.language),
                subtitle: Text(nativeLanguageNames[scope.locale.value?.languageCode] ?? ''),
                onTap: () => _pickLanguage(context, scope.locale),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _pickLanguage(BuildContext context, LocaleController controller) async {
    final code = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final c in supportedLanguageCodes)
              ListTile(
                title: Text(nativeLanguageNames[c]!, style: const TextStyle(fontSize: 20)),
                trailing: controller.value?.languageCode == c ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, c),
              ),
          ],
        ),
      ),
    );
    if (code != null) await controller.choose(code);
  }
}
