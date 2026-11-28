import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/scope/app_scope.dart';
import '../../data/api.dart';
import '../../data/crops.dart';
import '../../data/models.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/common.dart';

/// GST state codes for the states we launch in (plus a few neighbours).
const indianStates = <String, String>{
  'Karnataka': '29',
  'Kerala': '32',
  'Tamil Nadu': '33',
  'Andhra Pradesh': '37',
  'Telangana': '36',
  'Maharashtra': '27',
  'Goa': '30',
  'Madhya Pradesh': '23',
  'Uttar Pradesh': '09',
  'Gujarat': '24',
  'Rajasthan': '08',
  'Punjab': '03',
};

class MandiSetupScreen extends StatefulWidget {
  const MandiSetupScreen({super.key});

  @override
  State<MandiSetupScreen> createState() => _MandiSetupScreenState();
}

class _MandiSetupScreenState extends State<MandiSetupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _village = TextEditingController();
  final _district = TextEditingController();
  final _gstin = TextEditingController();
  String _state = 'Karnataka';
  String _crop = 'arecanut';
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _village, _district, _gstin]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _create() async {
    if (!_form.currentState!.validate()) return;
    final session = AppScope.of(context).session;
    final locale = Localizations.localeOf(context).languageCode;
    setState(() => _busy = true);
    final id = await runGuarded(context, () => Api.instance.createMandi({
          'name': _name.text.trim(),
          'village': _village.text.trim(),
          'district': _district.text.trim(),
          'state': _state,
          'stateCode': indianStates[_state],
          'gstin': _gstin.text.trim(),
          'cropId': _crop,
          'locale': locale,
        }));
    if (!mounted) return;
    setState(() => _busy = false);
    if (id != null) {
      await session.selectMandi(id);
      if (mounted) context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    String? req(String? v) => (v ?? '').trim().isEmpty ? l.required : null;
    return Scaffold(
      appBar: AppBar(title: Text(l.setupMandi)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(controller: _name, decoration: InputDecoration(labelText: l.mandiName), validator: req),
            const SizedBox(height: 12),
            TextFormField(controller: _village, decoration: InputDecoration(labelText: l.village)),
            const SizedBox(height: 12),
            TextFormField(controller: _district, decoration: InputDecoration(labelText: l.district), validator: req),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _state,
              decoration: InputDecoration(labelText: l.state),
              items: [for (final s in indianStates.keys) DropdownMenuItem(value: s, child: Text(s))],
              onChanged: (v) => setState(() => _state = v!),
            ),
            const SizedBox(height: 12),
            FutureBuilder<List<CropTemplate>>(
              future: Crops.all(),
              builder: (context, snap) => DropdownButtonFormField<String>(
                initialValue: _crop,
                decoration: InputDecoration(labelText: l.mainCrop),
                items: [
                  for (final c in snap.data ?? const <CropTemplate>[]) DropdownMenuItem(value: c.id, child: Text(c.name(locale))),
                  if (snap.data == null) DropdownMenuItem(value: _crop, child: Text(_crop)),
                ],
                onChanged: (v) => setState(() => _crop = v!),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _gstin,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(labelText: l.gstinOptional),
              validator: (v) => (v ?? '').isEmpty || RegExp(r'^\d{2}[A-Z0-9]{13}$').hasMatch(v!.trim().toUpperCase()) ? null : l.required,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _busy ? null : _create, child: Text(l.createMandi)),
          ],
        ),
      ),
    );
  }
}
