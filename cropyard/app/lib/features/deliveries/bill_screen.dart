import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../data/crops.dart';
import '../../data/models.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/common.dart';

/// Settlement bill (patti). Rendered by Flutter — so Kannada, Hindi, Tamil and Telugu text is shaped
/// correctly — then shared as an image (shows inline on WhatsApp) or wrapped in a PDF for print.
/// First 6 characters of a document id, upper-cased — the bill number shown to people.
String shortId(String id) => (id.length > 6 ? id.substring(0, 6) : id).toUpperCase();

class BillScreen extends StatefulWidget {
  const BillScreen({super.key, required this.deliveryId});
  final String deliveryId;

  @override
  State<BillScreen> createState() => _BillScreenState();
}

class _BillScreenState extends State<BillScreen> {
  final _key = GlobalKey();

  Future<Uint8List> _png() async {
    final boundary = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  Future<Uint8List> _pdf() async {
    final png = await _png();
    final doc = pw.Document();
    final img = pw.MemoryImage(png);
    doc.addPage(pw.Page(pageFormat: PdfPageFormat.a5, margin: const pw.EdgeInsets.all(16), build: (_) => pw.Center(child: pw.Image(img))));
    return doc.save();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.bill)),
      body: NeedsMandi(builder: (context, session) {
        return StreamBuilder<Delivery>(
          stream: session.repo!.delivery(widget.deliveryId),
          builder: (context, snap) {
            final d = snap.data;
            if (d == null) return const Center(child: CircularProgressIndicator());
            return ListView(padding: const EdgeInsets.all(12), children: [
              RepaintBoundary(key: _key, child: BillView(delivery: d, mandi: session.mandi)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                FilledButton.icon(
                  icon: const Icon(Icons.share),
                  label: Text(l.shareImage),
                  onPressed: () async {
                    final png = await _png();
                    await SharePlus.instance.share(ShareParams(
                      files: [XFile.fromData(png, mimeType: 'image/png', name: 'bill-${shortId(d.id)}.png')],
                      text: '${session.mandi?.name ?? ''} – ${l.bill} ${d.farmerName}',
                    ));
                  },
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(l.sharePdf),
                  onPressed: () async => Printing.sharePdf(bytes: await _pdf(), filename: 'bill-${shortId(d.id)}.pdf'),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.print_outlined),
                  label: Text(l.printLabel),
                  onPressed: () async {
                    final bytes = await _pdf();
                    await Printing.layoutPdf(onLayout: (_) async => bytes);
                  },
                ),
              ]),
            ]);
          },
        );
      }),
    );
  }
}

class BillView extends StatelessWidget {
  const BillView({super.key, required this.delivery, required this.mandi});
  final Delivery delivery;
  final Mandi? mandi;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    const ink = Color(0xFF1F2A20);
    // Based on the theme's text style so the app font (and Indic fallbacks) always apply.
    final base = Theme.of(context).textTheme.bodyMedium!.copyWith(color: ink);
    final small = base.copyWith(fontSize: 12);
    final bold = base.copyWith(fontSize: 13, fontWeight: FontWeight.w700);
    return FutureBuilder<CropTemplate>(
      future: Crops.load(delivery.cropId),
      builder: (context, cropSnap) {
        final crop = cropSnap.data;
        String gradeName(String id) => crop?.grades.where((g) => g.id == id).firstOrNull?.label(locale) ?? id;
        return Container(
          color: Colors.white,
          padding: const EdgeInsets.all(16),
          child: DefaultTextStyle(
            style: small,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.asset('assets/branding/icon.png', width: 40)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(mandi?.name ?? '', style: base.copyWith(fontSize: 18, fontWeight: FontWeight.w800)),
                    Text([mandi?.village, mandi?.district].whereType<String>().where((e) => e.isNotEmpty).join(', ')),
                    if (mandi?.gstin != null) Text('GSTIN ${mandi!.gstin}'),
                  ]),
                ),
              ]),
              const Divider(color: ink),
              Row(children: [
                Expanded(child: Text('${l.bill} #${shortId(delivery.id)}', style: bold)),
                Text(formatDay(delivery.data['settledDayKey'] as String? ?? delivery.dayKey, locale)),
              ]),
              Text('${delivery.farmerName}  ${delivery.data['farmerVillage'] ?? ''}', style: bold),
              Text('${l.crop}: ${crop?.name(locale) ?? delivery.cropId}'),
              const SizedBox(height: 8),
              Table(
                columnWidths: const {0: FlexColumnWidth(2.2), 1: FlexColumnWidth(1), 2: FlexColumnWidth(1.6), 3: FlexColumnWidth(1.8), 4: FlexColumnWidth(2)},
                border: TableBorder(horizontalInside: BorderSide(color: Colors.grey.shade300)),
                children: [
                  TableRow(children: [l.grade, l.bags, l.netKg, l.grossRate, l.amount].map((t) => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(t, style: bold))).toList()),
                  for (final line in delivery.lines)
                    TableRow(children: [
                      gradeName('${line['grade']}'),
                      '${line['bags']}',
                      formatKg((line['netGrams'] as num?)?.toInt() ?? 0),
                      formatPaise((line['ratePerQuintalPaise'] as num?)?.toInt() ?? 0),
                      formatPaise((line['amountPaise'] as num?)?.toInt() ?? 0),
                    ].map((t) => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(t))).toList()),
                ],
              ),
              const SizedBox(height: 8),
              _r(l.grossAmount, formatPaise(delivery.grossAmountPaise)),
              for (final d in delivery.deductions) _r('− ${d['label'] ?? d['code']}', formatPaise((d['amountPaise'] as num?)?.toInt() ?? 0)),
              const Divider(color: ink),
              _r(l.netPayable, formatPaise(delivery.netAmountPaise), style: base.copyWith(fontSize: 16, fontWeight: FontWeight.w800)),
              _r(l.balanceAfter, '${formatPaise(delivery.balanceAfterPaise.abs())} ${delivery.balanceAfterPaise >= 0 ? '(${l.farmerOwes})' : '(${l.mandiOwes})'}'),
              const SizedBox(height: 10),
              Text('${l.appName} · ${l.tagline}', textAlign: TextAlign.center, style: base.copyWith(fontSize: 10, color: Colors.grey)),
            ]),
          ),
        );
      },
    );
  }

  Widget _r(String a, String b, {TextStyle? style}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [Expanded(child: Text(a, style: style)), Text(b, style: style ?? const TextStyle(fontWeight: FontWeight.w600))]),
      );
}
