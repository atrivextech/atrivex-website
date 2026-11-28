import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/session/session.dart';
import '../../data/api.dart';
import '../../data/crops.dart';
import '../../data/models.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/common.dart';
import 'settlement_preview.dart';

class _LineCtl {
  _LineCtl(this.grade, double tare) : tare = TextEditingController(text: tare == 0 ? '' : '$tare');
  String grade;
  final bags = TextEditingController();
  final gross = TextEditingController();
  final TextEditingController tare;
  final sample = TextEditingController();
  final moisture = TextEditingController();
  final rate = TextEditingController();

  LineInput toInput() => LineInput(
        grade: grade,
        bags: int.tryParse(bags.text) ?? 0,
        grossKg: double.tryParse(gross.text) ?? 0,
        tareKgPerBag: double.tryParse(tare.text) ?? 0,
        sampleKg: double.tryParse(sample.text) ?? 0,
        moisturePct: double.tryParse(moisture.text),
        ratePerQuintalPaise: parseRupeesToPaise(rate.text) ?? 0,
      );

  void dispose() {
    for (final c in [bags, gross, tare, sample, moisture, rate]) {
      c.dispose();
    }
  }
}

/// Produce received from a farmer, split by grade. Saving creates the delivery and asks the server
/// to settle it (credit the farmer and lock the bill).
class DeliveryFormScreen extends StatefulWidget {
  const DeliveryFormScreen({super.key, this.farmerId});
  final String? farmerId;

  @override
  State<DeliveryFormScreen> createState() => _DeliveryFormScreenState();
}

class _DeliveryFormScreenState extends State<DeliveryFormScreen> {
  Farmer? _farmer;
  CropTemplate? _crop;
  final _lines = <_LineCtl>[];
  bool _busy = false;

  @override
  void dispose() {
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  Future<void> _init(Session session) async {
    if (_crop != null) return;
    final cropId = session.mandi?.crops.firstOrNull ?? 'arecanut';
    final crop = await Crops.load(cropId);
    Farmer? farmer;
    if (widget.farmerId != null) {
      final d = await session.repo!.col('farmers').doc(widget.farmerId).get();
      if (d.exists) farmer = Farmer.fromDoc(d);
    }
    if (!mounted) return;
    setState(() {
      _crop = crop;
      _farmer = farmer;
      _lines.add(_LineCtl(crop.grades.first.id, crop.defaultTareKgPerBag));
    });
  }

  Future<void> _save(Session session) async {
    final l = AppLocalizations.of(context);
    final farmer = _farmer;
    if (farmer == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.chooseFarmer)));
      return;
    }
    final inputs = _lines.map((c) => c.toInput()).toList();
    final preview = previewSettlement(inputs, session.mandi?.deductions ?? const []);
    if (inputs.any((i) => i.ratePerQuintalPaise <= 0 || i.grossKg <= 0) || preview.lineNetGrams.any((n) => n <= 0)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.invalidAmount)));
      return;
    }
    setState(() => _busy = true);
    final id = await runGuarded(context, () async {
      final ref = session.repo!.col('deliveries').doc();
      await ref.set({
        'farmerId': farmer.id,
        'farmerName': farmer.name,
        'farmerVillage': farmer.village,
        'cropId': _crop!.id,
        'dayKey': istDayKey(),
        'lines': inputs.map((i) => i.toMap()).toList(),
        'createdBy': session.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await Api.instance.settleDelivery(session.mandiId!, ref.id);
      return ref.id;
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (id != null) context.pushReplacement('/delivery/$id');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(l.newDelivery)),
      body: NeedsMandi(builder: (context, session) {
        _init(session);
        final crop = _crop;
        if (crop == null) return const Center(child: CircularProgressIndicator());
        final preview = previewSettlement(_lines.map((c) => c.toInput()).toList(), session.mandi?.deductions ?? const []);
        return ListView(padding: const EdgeInsets.all(16), children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(_farmer?.name ?? l.chooseFarmer),
              subtitle: _farmer == null ? null : Text(_farmer!.village),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () async {
                final f = await pickFarmer(context);
                if (f != null) setState(() => _farmer = f);
              },
            ),
          ),
          Text('${l.crop}: ${crop.name(locale)}', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (var i = 0; i < _lines.length; i++) _lineCard(context, crop, i, preview, locale),
          TextButton.icon(
            onPressed: () => setState(() => _lines.add(_LineCtl(crop.grades.first.id, crop.defaultTareKgPerBag))),
            icon: const Icon(Icons.add),
            label: Text(l.addLine),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                _row(l.grossAmount, formatPaise(preview.grossPaise)),
                for (final d in preview.deductions) _row('− ${d.key}', formatPaise(d.value)),
                const Divider(),
                _row(l.netPayable, formatPaise(preview.netPaise), bold: true),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _busy || session.readOnly ? null : () => _save(session), child: Text(l.saveAndSettle)),
        ]);
      }),
    );
  }

  Widget _lineCard(BuildContext context, CropTemplate crop, int i, Preview preview, String locale) {
    final l = AppLocalizations.of(context);
    final c = _lines[i];
    Widget num(TextEditingController ctl, String label, {bool decimal = true}) => Expanded(
          child: TextField(
            controller: ctl,
            keyboardType: TextInputType.numberWithOptions(decimal: decimal),
            decoration: InputDecoration(labelText: label, isDense: true),
            onChanged: (_) => setState(() {}),
          ),
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          Row(children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: c.grade,
                decoration: InputDecoration(labelText: l.grade, isDense: true),
                items: [for (final g in crop.grades) DropdownMenuItem(value: g.id, child: Text(g.label(locale)))],
                onChanged: (v) => setState(() => c.grade = v!),
              ),
            ),
            if (_lines.length > 1)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => setState(() => _lines.removeAt(i).dispose()),
              ),
          ]),
          const SizedBox(height: 8),
          Row(children: [num(c.bags, l.bags, decimal: false), const SizedBox(width: 8), num(c.gross, l.grossKg)]),
          const SizedBox(height: 8),
          Row(children: [num(c.tare, l.tarePerBag), const SizedBox(width: 8), num(c.sample, l.sampleKg), const SizedBox(width: 8), num(c.moisture, l.moisture)]),
          const SizedBox(height: 8),
          Row(children: [num(c.rate, l.ratePerQuintal)]),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text('${l.netKg}: ${formatKg(preview.lineNetGrams[i].clamp(0, 1 << 40))} · ${formatPaise(preview.lineAmounts[i])}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ]),
      ),
    );
  }

  Widget _row(String a, String b, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(a)),
          Text(b, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500, fontSize: bold ? 18 : null)),
        ]),
      );
}
