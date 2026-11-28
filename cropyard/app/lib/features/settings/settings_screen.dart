import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/format/money.dart';
import '../../core/locale/locale_controller.dart';
import '../../core/scope/app_scope.dart';
import '../../core/security/app_lock.dart';
import '../../core/session/session.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/common.dart';

const privacyPolicyUrl = 'https://atrivextech.com/cropyard/privacy';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scope = AppScope.of(context);
    final session = scope.session;
    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: ListenableBuilder(
        listenable: session,
        builder: (context, _) => ListView(children: [
          if (session.mandi != null && session.member?.role == 'owner') ...[
            ListTile(leading: const Icon(Icons.storefront_outlined), title: Text(l.mandiProfile), subtitle: Text(session.mandi!.name), onTap: () => _profile(context, session)),
            ListTile(leading: const Icon(Icons.percent), title: Text(l.interestSettings), onTap: () => _interest(context, session)),
            ListTile(leading: const Icon(Icons.receipt_long_outlined), title: Text(l.deductionsSettings), onTap: () => _deductions(context, session)),
            ListTile(leading: const Icon(Icons.group_outlined), title: Text(l.staff), onTap: () => context.push('/settings/staff')),
          ],
          ListTile(
            leading: const Icon(Icons.translate),
            title: Text(l.language),
            subtitle: Text(nativeLanguageNames[scope.locale.value?.languageCode] ?? ''),
            onTap: () async {
              final code = await showModalBottomSheet<String>(
                context: context,
                builder: (c) => SafeArea(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    for (final c2 in supportedLanguageCodes) ListTile(title: Text(nativeLanguageNames[c2]!, style: const TextStyle(fontSize: 20)), onTap: () => Navigator.pop(c, c2)),
                  ]),
                ),
              );
              if (code != null) {
                await scope.locale.choose(code);
                await session.saveLocale(code);
              }
            },
          ),
          const _AppLockTile(),
          ListTile(leading: const Icon(Icons.privacy_tip_outlined), title: Text(l.privacyPolicy), onTap: () => launchUrl(Uri.parse(privacyPolicyUrl))),
          if (session.user != null) ...[
            const Divider(),
            ListTile(leading: const Icon(Icons.logout), title: Text(l.logout), onTap: session.signOut),
            ListTile(
              leading: Icon(Icons.delete_forever_outlined, color: Theme.of(context).colorScheme.error),
              title: Text(l.deleteAccount, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              onTap: () async {
                if (!await confirmDialog(context, l.deleteAccountConfirm, okLabel: l.delete)) return;
                if (!context.mounted) return;
                final ok = await runGuarded(context, () async {
                  await Api.instance.deleteAccount();
                  return true;
                });
                if (ok != null) await session.signOut();
              },
            ),
          ],
        ]),
      ),
    );
  }

  Future<void> _profile(BuildContext context, Session session) async {
    final l = AppLocalizations.of(context);
    final m = session.mandi!;
    final name = TextEditingController(text: m.name);
    final village = TextEditingController(text: m.village ?? '');
    final gstin = TextEditingController(text: m.gstin ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.mandiProfile),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: InputDecoration(labelText: l.mandiName)),
          TextField(controller: village, decoration: InputDecoration(labelText: l.village)),
          TextField(controller: gstin, textCapitalization: TextCapitalization.characters, decoration: InputDecoration(labelText: l.gstinOptional)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.save)),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await runGuarded(context, () => session.repo!.updateMandi({'name': name.text.trim(), 'village': village.text.trim(), 'gstin': gstin.text.trim().toUpperCase()}, uid: session.uid), success: l.save);
    }
  }

  Future<void> _interest(BuildContext context, Session session) async {
    final l = AppLocalizations.of(context);
    final i = session.mandi!.interest;
    String rupees(Object? bps) => bps == null ? '' : ((bps as num) / 100).toString();
    var mode = (i['mode'] as String?) ?? 'none';
    final rate = TextEditingController(text: rupees(i['rateBpsPerMonth']));
    final grace = TextEditingController(text: '${i['graceDays'] ?? 0}');
    final penDays = TextEditingController(text: i['penaltyAfterDays'] == null ? '' : '${i['penaltyAfterDays']}');
    final penRate = TextEditingController(text: rupees(i['penaltyRateBpsPerMonth']));
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.interestSettings),
        content: StatefulBuilder(
          builder: (c, setState) => SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SegmentedButton<String>(
                segments: [ButtonSegment(value: 'none', label: Text(l.interestNone)), ButtonSegment(value: 'simple', label: Text(l.interestSimple))],
                selected: {mode},
                onSelectionChanged: (s) => setState(() => mode = s.first),
              ),
              if (mode == 'simple') ...[
                TextField(controller: rate, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: l.ratePer100, hintText: '1.5')),
                TextField(controller: grace, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l.graceDays)),
                TextField(controller: penDays, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l.penaltyAfterDays)),
                TextField(controller: penRate, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: l.penaltyRate)),
              ],
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.save)),
        ],
      ),
    );
    int? bps(String s) => double.tryParse(s) == null ? null : (double.parse(s) * 100).round();
    if (ok == true && context.mounted) {
      await runGuarded(context, () => session.repo!.updateMandi({
            'settings.interest': {
              'mode': mode,
              'rateBpsPerMonth': bps(rate.text) ?? 0,
              'graceDays': int.tryParse(grace.text) ?? 0,
              'penaltyAfterDays': ?int.tryParse(penDays.text),
              'penaltyRateBpsPerMonth': ?bps(penRate.text),
            },
          }, uid: session.uid), success: l.save);
    }
  }

  Future<void> _deductions(BuildContext context, Session session) async {
    final l = AppLocalizations.of(context);
    final current = {for (final d in session.mandi!.deductions) '${d['code']}': d};
    String rupees(String code) => current[code]?['valuePaise'] == null ? '' : '${(current[code]!['valuePaise'] as num) / 100}';
    String pct(String code) => current[code]?['valueBps'] == null ? '' : '${(current[code]!['valueBps'] as num) / 100}';
    final hamali = TextEditingController(text: rupees('hamali'));
    final commission = TextEditingController(text: pct('commission'));
    final fee = TextEditingController(text: pct('marketFee'));
    final transport = TextEditingController(text: rupees('transport'));
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.deductionsSettings),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final (ctl, label) in [(hamali, l.dedHamali), (commission, l.dedCommission), (fee, l.dedMarketFee), (transport, l.dedTransport)])
            TextField(controller: ctl, keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))], decoration: InputDecoration(labelText: label)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.save)),
        ],
      ),
    );
    int pctBps(String s) => ((double.tryParse(s) ?? 0) * 100).round();
    if (ok == true && context.mounted) {
      final list = [
        {'code': 'hamali', 'label': l.catLabour, 'type': 'perBag', 'valuePaise': parseRupeesToPaise(hamali.text) ?? 0},
        {'code': 'commission', 'label': l.dedCommission.replaceAll(' %', ''), 'type': 'percent', 'valueBps': pctBps(commission.text)},
        {'code': 'marketFee', 'label': l.dedMarketFee.replaceAll(' %', ''), 'type': 'percent', 'valueBps': pctBps(fee.text)},
        {'code': 'transport', 'label': l.catTransport, 'type': 'flat', 'valuePaise': parseRupeesToPaise(transport.text) ?? 0},
      ];
      await runGuarded(context, () => session.repo!.updateMandi({'settings.deductions': list}, uid: session.uid), success: l.save);
    }
  }
}

class _AppLockTile extends StatefulWidget {
  const _AppLockTile();

  @override
  State<_AppLockTile> createState() => _AppLockTileState();
}

class _AppLockTileState extends State<_AppLockTile> {
  bool? _on;

  @override
  void initState() {
    super.initState();
    AppLock.isEnabled().then((v) => mounted ? setState(() => _on = v) : null);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SwitchListTile(
      secondary: const Icon(Icons.fingerprint),
      title: Text(l.appLock),
      value: _on ?? false,
      onChanged: _on == null
          ? null
          : (v) async {
              final ok = await AppLock.setEnabled(v, l.unlockReason);
              if (ok && mounted) setState(() => _on = v);
            },
    );
  }
}

/// Owner: staff list, pending invites, invite by mobile with permissions.
class StaffScreen extends StatelessWidget {
  const StaffScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.staff)),
      body: NeedsMandi(builder: (context, session) {
        return ListView(children: [
          StreamBuilder<List<Member>>(
            stream: session.repo!.members(),
            builder: (context, snap) => Column(children: [
              for (final m in snap.data ?? const <Member>[])
                ListTile(
                  leading: const Icon(Icons.person),
                  title: Text(m.name.isEmpty ? (m.role == 'owner' ? l.roleOwner : (m.uid.length > 6 ? m.uid.substring(0, 6) : m.uid)) : m.name),
                  subtitle: Text('${switch (m.role) { 'owner' => l.roleOwner, 'manager' => l.roleManager, _ => l.roleStaff }} ${m.phone}'),
                  trailing: m.role == 'owner'
                      ? null
                      : IconButton(icon: const Icon(Icons.person_remove_outlined), tooltip: l.remove, onPressed: () => runGuarded(context, () => Api.instance.removeStaff(session.mandiId!, uid: m.uid))),
                ),
            ]),
          ),
          StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
            stream: session.repo!.pendingInvites(),
            builder: (context, snap) => Column(children: [
              for (final i in snap.data ?? const <QueryDocumentSnapshot<Map<String, dynamic>>>[])
                ListTile(
                  leading: const Icon(Icons.hourglass_top),
                  title: Text('${i.data()['name']} · ${i.data()['phone']}'),
                  subtitle: Text(l.invitePending),
                  trailing: IconButton(icon: const Icon(Icons.close), onPressed: () => runGuarded(context, () => Api.instance.removeStaff(session.mandiId!, inviteId: i.id))),
                ),
            ]),
          ),
        ]);
      }),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.person_add),
        label: Text(l.inviteStaff),
        onPressed: () => _invite(context, AppScope.of(context).session),
      ),
    );
  }

  Future<void> _invite(BuildContext context, Session session) async {
    final l = AppLocalizations.of(context);
    final name = TextEditingController();
    final phone = TextEditingController();
    var role = 'staff';
    final perms = {'viewIds': false, 'viewCases': false, 'editInterest': false, 'closeDay': true, 'exportData': false};
    final labels = {'viewIds': l.permViewIds, 'viewCases': l.permViewCases, 'editInterest': l.permEditInterest, 'closeDay': l.permCloseDay, 'exportData': l.permExport};
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.inviteStaff),
        content: StatefulBuilder(
          builder: (c, setState) => SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: name, decoration: InputDecoration(labelText: l.name)),
              TextField(controller: phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: l.mobile, prefixText: '+91 ')),
              Text(l.inviteHelp, style: Theme.of(c).textTheme.bodySmall),
              SegmentedButton<String>(
                segments: [ButtonSegment(value: 'staff', label: Text(l.roleStaff)), ButtonSegment(value: 'manager', label: Text(l.roleManager))],
                selected: {role},
                onSelectionChanged: (s) => setState(() => role = s.first),
              ),
              for (final p in perms.keys)
                CheckboxListTile(contentPadding: EdgeInsets.zero, dense: true, value: perms[p], title: Text(labels[p]!), onChanged: (v) => setState(() => perms[p] = v ?? false)),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.inviteStaff)),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await runGuarded(context, () => Api.instance.inviteStaff({'mandiId': session.mandiId, 'name': name.text.trim(), 'phone': phone.text, 'role': role, 'permissions': perms}), success: l.invitePending);
    }
    name.dispose();
    phone.dispose();
  }
}
