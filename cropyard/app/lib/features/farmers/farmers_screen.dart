import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/money.dart';
import '../../core/scope/app_scope.dart';
import '../../core/session/session.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/common.dart';
import '../reports/excel_tools.dart';

/// Farmer list with search, totals and "add farmer" (server enforces the plan's farmer limit).
class FarmersScreen extends StatefulWidget {
  const FarmersScreen({super.key});

  @override
  State<FarmersScreen> createState() => _FarmersScreenState();
}

class _FarmersScreenState extends State<FarmersScreen> {
  String _query = '';
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.farmers), actions: [
        PopupMenuButton<String>(
          onSelected: (v) {
            final session = AppScope.of(context).session;
            if (v == 'archived') setState(() => _showArchived = !_showArchived);
            if (v == 'import' && session.repo != null) importFarmersFromExcel(context, session);
          },
          itemBuilder: (c) => [
            CheckedPopupMenuItem(value: 'archived', checked: _showArchived, child: Text(l.archived)),
            PopupMenuItem(value: 'import', child: Text(l.importExcel)),
          ],
        ),
      ]),
      body: NeedsMandi(builder: (context, session) {
        return Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l.searchFarmers),
              onChanged: (v) => setState(() => _query = v.toLowerCase()),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Farmer>>(
              stream: session.repo!.farmers(includeArchived: true),
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final all = snap.data!.where((f) => _showArchived ? !f.active : f.active).toList();
                final list = all.where((f) => _query.isEmpty || '${f.name} ${f.village} ${f.phone}'.toLowerCase().contains(_query)).toList();
                if (all.isEmpty) return EmptyState(text: l.noFarmersYet, icon: Icons.people_outline);
                final total = all.fold<int>(0, (s, f) => s + f.balancePaise);
                return ListView.separated(
                  itemCount: list.length + 1,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return ListTile(
                        title: Text('${l.activeFarmers}: ${all.length}'),
                        trailing: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text(l.dashboardOutstanding, style: Theme.of(context).textTheme.labelSmall),
                          MoneyText(total),
                        ]),
                      );
                    }
                    final f = list[i - 1];
                    return ListTile(
                      leading: CircleAvatar(child: Text(f.name.isEmpty ? '?' : f.name.characters.first.toUpperCase())),
                      title: Text(f.name),
                      subtitle: Text([f.village, f.phone.replaceFirst('+91', '')].where((e) => e.isNotEmpty).join(' · ')),
                      trailing: MoneyText(f.balancePaise),
                      onTap: () => context.push('/farmers/${f.id}'),
                    );
                  },
                );
              },
            ),
          ),
        ]);
      }),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          final session = AppScope.of(context).session;
          if (session.repo == null) return;
          showAddFarmer(context, session);
        },
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(l.addFarmer),
      ),
    );
  }
}

Future<void> showAddFarmer(BuildContext context, Session session) async {
  final l = AppLocalizations.of(context);
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final phone = TextEditingController();
  final village = TextEditingController();
  final opening = TextEditingController();
  var consent = false;
  final id = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) => Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(c).viewInsets.bottom + 16),
        child: Form(
          key: form,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(l.addFarmer, style: Theme.of(c).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextFormField(controller: name, autofocus: true, decoration: InputDecoration(labelText: l.name), validator: (v) => (v ?? '').trim().isEmpty ? l.required : null),
            const SizedBox(height: 8),
            TextFormField(
              controller: phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
              decoration: InputDecoration(labelText: l.mobile, prefixText: '+91 '),
              validator: (v) => RegExp(r'^[6-9]\d{9}$').hasMatch(v ?? '') ? null : l.invalidPhone,
            ),
            const SizedBox(height: 8),
            TextFormField(controller: village, decoration: InputDecoration(labelText: l.village)),
            const SizedBox(height: 8),
            MoneyField(controller: opening, label: '${l.balance} (${l.farmerOwes})', required: false),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: consent,
              onChanged: (v) => setState(() => consent = v ?? false),
              title: Text(l.consentLabel),
            ),
            FilledButton(
              onPressed: !consent
                  ? null
                  : () async {
                      if (!form.currentState!.validate()) return;
                      final newId = await runGuarded(c, () => Api.instance.addFarmer({
                            'mandiId': session.mandiId,
                            'name': name.text.trim(),
                            'phone': phone.text,
                            'village': village.text.trim(),
                            'consentMethod': 'signature',
                          }));
                      if (newId == null) return;
                      final openingPaise = parseRupeesToPaise(opening.text) ?? 0;
                      if (openingPaise > 0 && c.mounted) {
                        await runGuarded(c, () => Api.instance.postLedgerEntry({
                              'mandiId': session.mandiId,
                              'farmerId': newId,
                              'type': 'ADVANCE',
                              'amountPaise': openingPaise,
                              'mode': 'cash',
                              'note': 'Opening balance',
                              'clientEntryId': Api.newId(),
                            }));
                      }
                      if (c.mounted) Navigator.pop(c, newId);
                    },
              child: Text(l.save),
            ),
          ]),
        ),
      ),
    ),
  );
  for (final ctl in [name, phone, village, opening]) {
    ctl.dispose();
  }
  if (id != null && context.mounted) context.push('/farmers/$id');
}
