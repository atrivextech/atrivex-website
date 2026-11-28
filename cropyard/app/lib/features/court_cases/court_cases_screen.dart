import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/session/session.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/common.dart';

/// Court cases (cheque bounce §138, civil recovery …) with hearing reminders.
/// The daily reminder function notifies owners and managers 7 days and 1 day before each hearing.
class CourtCasesScreen extends StatelessWidget {
  const CourtCasesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return NeedsMandi(builder: (context, session) {
      if (!session.can('viewCases')) return EmptyState(text: l.permViewCases, icon: Icons.lock_outline);
      return Scaffold(
        body: StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
          stream: session.repo!.list('courtCases', orderBy: 'nextHearingDate', descending: false),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            if (snap.data!.isEmpty) return EmptyState(text: l.empty, icon: Icons.gavel_outlined);
            return ListView(children: [
              for (final d in snap.data!)
                ListTile(
                  leading: Icon(d.data()['status'] == 'closed' ? Icons.check_circle_outline : Icons.gavel),
                  title: Text('${d.data()['farmerName'] ?? ''} · ${d.data()['court'] ?? ''}'),
                  subtitle: Text('${l.nextHearing}: ${formatDay(d.data()['nextHearingDate'] as String?, locale)}\n${d.data()['caseNumber'] ?? d.data()['cnr'] ?? ''}'),
                  isThreeLine: true,
                  trailing: Text(d.data()['status'] == 'closed' ? l.statusClosed : l.statusOpen),
                  onTap: () => showCaseForm(context, session, doc: d),
                ),
            ]);
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => showCaseForm(context, session),
          icon: const Icon(Icons.add),
          label: Text(l.addCase),
        ),
      );
    });
  }
}

Future<void> showCaseForm(BuildContext context, Session session, {QueryDocumentSnapshot<Map<String, dynamic>>? doc}) async {
  final l = AppLocalizations.of(context);
  final d = doc?.data() ?? {};
  final form = GlobalKey<FormState>();
  final court = TextEditingController(text: d['court'] as String? ?? '');
  final cnr = TextEditingController(text: d['cnr'] as String? ?? '');
  final caseNo = TextEditingController(text: d['caseNumber'] as String? ?? '');
  final advocate = TextEditingController(text: d['advocate'] as String? ?? '');
  final fees = TextEditingController(text: d['feesPaise'] == null ? '' : '${(d['feesPaise'] as num) / 100}');
  final notes = TextEditingController(text: d['notes'] as String? ?? '');
  var type = d['caseType'] as String? ?? 'NI138';
  var status = d['status'] as String? ?? 'open';
  String? hearing = d['nextHearingDate'] as String?;
  String? farmerId = d['farmerId'] as String?;
  String? farmerName = d['farmerName'] as String?;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (c) => StatefulBuilder(builder: (c, setState) {
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(c).viewInsets.bottom + 16),
        child: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(l.addCase, style: Theme.of(c).textTheme.titleLarge),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline),
                title: Text(farmerName ?? l.chooseFarmer),
                onTap: () async {
                  final f = await pickFarmer(c);
                  if (f != null) setState(() => (farmerId, farmerName) = (f.id, f.name));
                },
              ),
              DropdownButtonFormField<String>(
                initialValue: type,
                decoration: InputDecoration(labelText: l.caseType),
                items: [
                  DropdownMenuItem(value: 'NI138', child: Text(l.caseNI138)),
                  DropdownMenuItem(value: 'civil', child: Text(l.caseCivil)),
                  DropdownMenuItem(value: 'other', child: Text(l.caseOther)),
                ],
                onChanged: (v) => type = v!,
              ),
              TextFormField(controller: court, decoration: InputDecoration(labelText: l.court), validator: (v) => (v ?? '').isEmpty ? l.required : null),
              TextFormField(controller: caseNo, decoration: InputDecoration(labelText: l.caseNumber)),
              TextFormField(controller: cnr, textCapitalization: TextCapitalization.characters, decoration: InputDecoration(labelText: l.cnr)),
              TextFormField(controller: advocate, decoration: InputDecoration(labelText: l.advocate)),
              MoneyField(controller: fees, label: l.fees, required: false),
              const SizedBox(height: 8),
              DayKeyField(label: l.nextHearing, value: hearing, onChanged: (v) => setState(() => hearing = v)),
              TextFormField(controller: notes, maxLines: 2, decoration: InputDecoration(labelText: l.note)),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.markClosed),
                value: status == 'closed',
                onChanged: (v) => setState(() => status = v ? 'closed' : 'open'),
              ),
              TextButton.icon(
                icon: const Icon(Icons.open_in_new),
                label: Text(l.openEcourts),
                onPressed: () => launchUrl(Uri.parse('https://services.ecourts.gov.in/ecourtindia_v6/'), mode: LaunchMode.externalApplication),
              ),
              FilledButton(
                onPressed: () async {
                  if (!form.currentState!.validate() || farmerId == null) return;
                  final data = {
                    'farmerId': farmerId,
                    'farmerName': farmerName,
                    'caseType': type,
                    'court': court.text.trim(),
                    'caseNumber': caseNo.text.trim(),
                    'cnr': cnr.text.trim().toUpperCase(),
                    'advocate': advocate.text.trim(),
                    'feesPaise': parseRupeesToPaise(fees.text),
                    'nextHearingDate': hearing,
                    'notes': notes.text.trim(),
                    'status': status,
                  };
                  await runGuarded(c, () => doc == null
                      ? session.repo!.add('courtCases', data, uid: session.uid)
                      : session.repo!.update('courtCases', doc.id, data, uid: session.uid));
                  if (c.mounted) Navigator.pop(c);
                },
                child: Text(l.save),
              ),
            ]),
          ),
        ),
      );
    }),
  );
  for (final ctl in [court, cnr, caseNo, advocate, fees, notes]) {
    ctl.dispose();
  }
}
