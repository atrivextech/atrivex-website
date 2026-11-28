/// Same maths as functions/src/deliveries/settlement.ts — used only for the live preview while typing.
/// The server recomputes the bill when it is saved; its numbers are the ones that count.
library;

class LineInput {
  LineInput({required this.grade, required this.bags, required this.grossKg, required this.tareKgPerBag, required this.sampleKg, this.moisturePct, required this.ratePerQuintalPaise});
  final String grade;
  final int bags;
  final double grossKg;
  final double tareKgPerBag;
  final double sampleKg;
  final double? moisturePct;
  final int ratePerQuintalPaise;

  Map<String, dynamic> toMap() => {
        'grade': grade,
        'bags': bags,
        'grossKg': grossKg,
        'tareKgPerBag': tareKgPerBag,
        'sampleKg': sampleKg,
        'moisturePct': ?moisturePct,
        'ratePerQuintalPaise': ratePerQuintalPaise,
      };
}

class Preview {
  Preview(this.lineNetGrams, this.lineAmounts, this.grossPaise, this.deductions, this.netPaise, this.totalBags, this.totalNetGrams);
  final List<int> lineNetGrams;
  final List<int> lineAmounts;
  final int grossPaise;
  final List<MapEntry<String, int>> deductions;
  final int netPaise;
  final int totalBags;
  final int totalNetGrams;
}

int _g(double kg) => (kg * 1000).round();

Preview previewSettlement(List<LineInput> lines, List<Map<String, dynamic>> rules) {
  final nets = [for (final l in lines) _g(l.grossKg) - l.bags * _g(l.tareKgPerBag) - _g(l.sampleKg)];
  final amounts = [for (var i = 0; i < lines.length; i++) nets[i] <= 0 ? 0 : (nets[i] * lines[i].ratePerQuintalPaise / 100000).round()];
  final gross = amounts.fold<int>(0, (s, a) => s + a);
  final bags = lines.fold<int>(0, (s, l) => s + l.bags);
  final netGrams = nets.where((n) => n > 0).fold<int>(0, (s, n) => s + n);
  final deductions = <MapEntry<String, int>>[];
  for (final r in rules) {
    final type = r['type'];
    final v = (r['valuePaise'] as num?)?.toInt() ?? 0;
    final bps = (r['valueBps'] as num?)?.toInt() ?? 0;
    final amt = switch (type) {
      'perBag' => bags * v,
      'perQuintal' => (netGrams * v / 100000).round(),
      'percent' => (gross * bps / 10000).round(),
      'flat' => v,
      _ => 0,
    };
    if (amt > 0) deductions.add(MapEntry('${r['label'] ?? r['code']}', amt));
  }
  final ded = deductions.fold<int>(0, (s, d) => s + d.value);
  return Preview(nets, amounts, gross, deductions, gross - ded, bags, netGrams);
}
