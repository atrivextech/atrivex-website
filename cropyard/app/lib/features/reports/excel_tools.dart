import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/session/session.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/common.dart';

Future<void> _shareXlsx(List<int> bytes, String name) => SharePlus.instance.share(ShareParams(
      files: [XFile.fromData(Uint8List.fromList(bytes), mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', name: name)],
    ));

/// Farmers with balances → Excel (owners always own their data, on every plan).
Future<void> exportFarmers(BuildContext context, Session session) => runGuarded(context, () async {
      final farmers = (await session.repo!.col('farmers').orderBy('name').get()).docs.map(Farmer.fromDoc).toList();
      final excel = Excel.createExcel();
      final sheet = excel['Farmers'];
      sheet.appendRow([TextCellValue('Name'), TextCellValue('Mobile'), TextCellValue('Village'), TextCellValue('Status'), TextCellValue('Balance (₹, + = farmer owes)')]);
      for (final f in farmers) {
        sheet.appendRow([TextCellValue(f.name), TextCellValue(f.phone), TextCellValue(f.village), TextCellValue(f.active ? 'active' : 'archived'), DoubleCellValue(f.balancePaise / 100)]);
      }
      excel.delete('Sheet1');
      await _shareXlsx(excel.save()!, 'cropyard-farmers-${istDayKey()}.xlsx');
    });

/// Every ledger entry → Excel, for the CA or for backup.
Future<void> exportLedger(BuildContext context, Session session) => runGuarded(context, () async {
      final farmers = {for (final d in (await session.repo!.col('farmers').get()).docs) d.id: '${d.data()['name']}'};
      final entries = (await session.repo!.col('ledger').orderBy('dayKey').get()).docs;
      final excel = Excel.createExcel();
      final sheet = excel['Ledger'];
      sheet.appendRow(['Date', 'Farmer', 'Type', 'Debit (₹)', 'Credit (₹)', 'Mode', 'Balance after (₹)', 'Note'].map(TextCellValue.new).toList());
      for (final d in entries) {
        final e = LedgerEntry(d.id, d.data());
        sheet.appendRow([
          TextCellValue(e.dayKey),
          TextCellValue(farmers['${e.data['farmerId']}'] ?? ''),
          TextCellValue(e.type),
          DoubleCellValue(e.isDebit ? e.amountPaise / 100 : 0),
          DoubleCellValue(e.isDebit ? 0 : e.amountPaise / 100),
          TextCellValue(e.mode),
          DoubleCellValue(e.balanceAfterPaise / 100),
          TextCellValue(e.note ?? ''),
        ]);
      }
      excel.delete('Sheet1');
      await _shareXlsx(excel.save()!, 'cropyard-ledger-${istDayKey()}.xlsx');
    });

/// Paper khata → app. Columns: Name, Mobile, Village, Opening balance (₹). First row is a header.
Future<void> importFarmersFromExcel(BuildContext context, Session session) async {
  final l = AppLocalizations.of(context);
  if (!await confirmDialog(context, l.importHelp, okLabel: l.importExcel)) return;
  final picked = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['xlsx']);
  if (picked.isEmpty || !context.mounted) return;
  final bytes = await picked.single.readAsBytes();
  if (!context.mounted) return;
  await runGuarded(context, () async {
    final excel = Excel.decodeBytes(bytes);
    final table = excel.tables.values.first;
    String cell(List<Data?> row, int i) => i < row.length ? '${row[i]?.value ?? ''}'.trim() : '';
    final rows = <Map<String, dynamic>>[];
    for (final row in table.rows.skip(1)) {
      final name = cell(row, 0);
      if (name.isEmpty) continue;
      rows.add({
        'name': name,
        'phone': cell(row, 1).replaceAll(RegExp(r'\D'), ''),
        'village': cell(row, 2),
        'openingBalancePaise': parseRupeesToPaise(cell(row, 3)) ?? 0,
      });
    }
    var added = 0;
    for (var i = 0; i < rows.length; i += 100) {
      final r = await Api.instance.importFarmers(session.mandiId!, rows.sublist(i, i + 100 > rows.length ? rows.length : i + 100));
      added += (r['added'] as num?)?.toInt() ?? 0;
    }
    return added;
  }).then((added) {
    if (added != null && context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.importDone(added))));
  });
}
