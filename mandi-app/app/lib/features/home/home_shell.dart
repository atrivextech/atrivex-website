import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../dashboard/dashboard_screen.dart';
import '../farmers/farmers_screen.dart';
import '../market_rates/market_rates_screen.dart';
import '../more/more_screen.dart';

/// Bottom navigation: Home · Farmers · Market rates · More.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _pages = <Widget>[DashboardScreen(), FarmersScreen(), MarketRatesScreen(), MoreScreen()];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: l.navHome),
          NavigationDestination(icon: const Icon(Icons.people_outline), selectedIcon: const Icon(Icons.people), label: l.navFarmers),
          NavigationDestination(icon: const Icon(Icons.trending_up), label: l.navRates),
          NavigationDestination(icon: const Icon(Icons.grid_view_outlined), selectedIcon: const Icon(Icons.grid_view), label: l.navMore),
        ],
      ),
    );
  }
}
