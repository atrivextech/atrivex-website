import 'package:material_ui/material_ui.dart';

import '../../core/format/money.dart';
import '../../data/api.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/common.dart';

/// Today's cash book (opening + in − out = cash in hand) and "close the day".
class DayCloseScreen extends StatefulWidget {
  const DayCloseScreen({super.key});

  @override
  State<DayCloseScreen> createState() => _DayCloseScreenState();
}

class _DayCloseScreenState extends State<DayCloseScreen> {
  Future<Map<String, dynamic>>? _summary;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return NeedsMandi(builder: (context, session) {
      _summary ??= Api.instance.closeDay(session.mandiId!, dryRun: true);
      return FutureBuilder<Map<String, dynamic>>(
        future: _summary,
        builder: (context, snap) {
          if (snap.hasError) return EmptyState(text: Api.message(l, snap.error!));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final s = snap.data!;
          int v(String k) => (s[k] as num?)?.toInt() ?? 0;
          return ListView(padding: const EdgeInsets.all(16), children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  _row(l.opening, formatPaise(v('openingPaise'))),
                  _row('+ ${l.cashIn}', formatPaise(v('inPaise'))),
                  _row('− ${l.cashOut}', formatPaise(v('outPaise'))),
                  const Divider(),
                  _row(l.closing, formatPaise(v('closingPaise')), big: true),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            if (s['closed'] == true)
              Center(child: Text(l.dayClosedDone))
            else
              FilledButton.icon(
                icon: const Icon(Icons.lock_clock),
                label: Text(l.dayClose),
                onPressed: !session.can('closeDay')
                    ? null
                    : () async {
                        if (!await confirmDialog(context, l.closeDayConfirm)) return;
                        if (!context.mounted) return;
                        final r = await runGuarded(context, () => Api.instance.closeDay(session.mandiId!), success: l.dayClosedDone);
                        if (r != null) setState(() => _summary = Future.value(r));
                      },
              ),
          ]);
        },
      );
    });
  }

  Widget _row(String a, String b, {bool big = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(a, style: TextStyle(fontSize: big ? 18 : 15))),
          Text(b, style: TextStyle(fontSize: big ? 22 : 15, fontWeight: big ? FontWeight.w800 : FontWeight.w500)),
        ]),
      );
}
