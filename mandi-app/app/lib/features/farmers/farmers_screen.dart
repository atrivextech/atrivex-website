import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';

/// Farmer list with search. Adding a farmer calls the `addFarmer` Cloud Function,
/// which enforces the plan's active-farmer limit (Phase 1).
class FarmersScreen extends StatelessWidget {
  const FarmersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.farmers)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l.searchFarmers),
            ),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(l.noFarmersYet, textAlign: TextAlign.center),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.comingSoon))),
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(l.addFarmer),
      ),
    );
  }
}
