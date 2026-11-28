import 'package:material_ui/material_ui.dart';

import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/scope/app_scope.dart';
import '../../core/session/session.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../l10n/generated/app_localizations.dart';

/// Runs [action], shows errors in the user's language, and an optional success message.
Future<T?> runGuarded<T>(BuildContext context, Future<T> Function() action, {String? success}) async {
  final l = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    final r = await action();
    if (success != null) messenger.showSnackBar(SnackBar(content: Text(success)));
    return r;
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(Api.message(l, e))));
    return null;
  }
}

Future<bool> confirmDialog(BuildContext context, String text, {String? okLabel}) async {
  final l = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      content: Text(text),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(okLabel ?? l.confirm)),
      ],
    ),
  );
  return ok ?? false;
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.text, this.icon = Icons.inbox_outlined});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
          ]),
        ),
      );
}

/// A balance shown in red when the farmer owes, green when the mandi owes.
class MoneyText extends StatelessWidget {
  const MoneyText(this.paise, {super.key, this.style, this.colorize = true});
  final int paise;
  final TextStyle? style;
  final bool colorize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = !colorize || paise == 0 ? null : (paise > 0 ? scheme.error : const Color(0xFF1B7F3B));
    return Text(formatPaise(paise.abs()), style: (style ?? const TextStyle()).copyWith(color: color, fontWeight: FontWeight.w700));
  }
}

class MoneyField extends StatelessWidget {
  const MoneyField({super.key, required this.controller, required this.label, this.required = true, this.autofocus = false});
  final TextEditingController controller;
  final String label;
  final bool required;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TextFormField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, prefixText: '₹ '),
      validator: (v) {
        if ((v ?? '').trim().isEmpty) return required ? l.required : null;
        final p = parseRupeesToPaise(v!);
        return p == null || (required && p <= 0) ? l.invalidAmount : null;
      },
    );
  }
}

/// Picks a date and keeps it as a "yyyy-mm-dd" day key.
class DayKeyField extends StatelessWidget {
  const DayKeyField({super.key, required this.label, required this.value, required this.onChanged, this.allowFuture = true});
  final String label;
  final String? value;
  final ValueChanged<String> onChanged;
  final bool allowFuture;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    return InkWell(
      onTap: () async {
        final now = DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: parseDayKey(value) ?? now,
          firstDate: DateTime(now.year - 5),
          lastDate: allowFuture ? DateTime(now.year + 5) : now,
        );
        if (picked != null) onChanged(dayKeyOf(picked));
      },
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, suffixIcon: const Icon(Icons.calendar_today_outlined)),
        child: Text(value == null ? '—' : formatDay(value, locale)),
      ),
    );
  }
}

/// Shows a message instead of [child] until the backend and a mandi are available.
class NeedsMandi extends StatelessWidget {
  const NeedsMandi({super.key, required this.builder});
  final Widget Function(BuildContext context, Session session) builder;

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context).session;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        if (!session.firebaseReady || session.mandiId == null) {
          return EmptyState(text: AppLocalizations.of(context).firebaseNotConfigured, icon: Icons.cloud_off_outlined);
        }
        return builder(context, session);
      },
    );
  }
}

/// Bottom sheet to choose a farmer, with search.
Future<Farmer?> pickFarmer(BuildContext context) {
  final session = AppScope.of(context).session;
  final l = AppLocalizations.of(context);
  return showModalBottomSheet<Farmer>(
    context: context,
    isScrollControlled: true,
    builder: (c) {
      var query = '';
      return StatefulBuilder(builder: (c, setState) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(c).size.height * 0.75,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  autofocus: true,
                  decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l.searchFarmers),
                  onChanged: (v) => setState(() => query = v.toLowerCase()),
                ),
              ),
              Expanded(
                child: StreamBuilder<List<Farmer>>(
                  stream: session.repo!.farmers(),
                  builder: (c, snap) {
                    final list = (snap.data ?? const <Farmer>[])
                        .where((f) => query.isEmpty || '${f.name} ${f.village} ${f.phone}'.toLowerCase().contains(query))
                        .toList();
                    if (list.isEmpty) return EmptyState(text: l.noFarmersYet);
                    return ListView(children: [
                      for (final f in list)
                        ListTile(
                          title: Text(f.name),
                          subtitle: Text([f.village, f.phone].where((e) => e.isNotEmpty).join(' · ')),
                          trailing: MoneyText(f.balancePaise),
                          onTap: () => Navigator.pop(c, f),
                        ),
                    ]);
                  },
                ),
              ),
            ]),
          ),
        );
      });
    },
  );
}

String modeLabel(AppLocalizations l, String mode) => switch (mode) {
      'cash' => l.modeCash,
      'bank' => l.modeBank,
      'upi' => l.modeUpi,
      'crop' => l.modeCrop,
      _ => mode,
    };

String entryTypeLabel(AppLocalizations l, String type) => switch (type) {
      'ADVANCE' => l.advance,
      'REPAYMENT' => l.repayment,
      'CROP_SETTLEMENT' => l.cropSettlement,
      'INTEREST' => l.interest,
      'ADJUSTMENT' => l.adjustment,
      'REVERSAL' => l.reverse,
      _ => type,
    };
