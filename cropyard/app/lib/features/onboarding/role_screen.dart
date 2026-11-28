import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/scope/app_scope.dart';
import '../../l10n/generated/app_localizations.dart';
import '../market_rates/market_rates_screen.dart';

/// First sign-in with no mandi and no farmer link: choose how to use the app.
class RoleScreen extends StatelessWidget {
  const RoleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final session = AppScope.of(context).session;
    return Scaffold(
      appBar: AppBar(title: Text(l.appName), actions: [
        IconButton(onPressed: session.signOut, icon: const Icon(Icons.logout), tooltip: l.logout),
      ]),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(l.whoAreYou, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          _Choice(icon: Icons.storefront, title: l.iRunMandi, subtitle: l.iRunMandiSub, onTap: () => context.push('/setup-mandi')),
          _Choice(
            icon: Icons.agriculture,
            title: l.iAmFarmer,
            subtitle: l.iAmFarmerSub,
            onTap: () => showDialog<void>(
              context: context,
              builder: (c) => AlertDialog(
                content: Text(l.farmerNotLinked),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(c), child: Text(l.cancel)),
                  FilledButton(
                    onPressed: () {
                      Navigator.pop(c);
                      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const MarketRatesScreen()));
                    },
                    child: Text(l.marketRates),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          leading: Icon(icon, size: 40, color: Theme.of(context).colorScheme.primary),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );
}
