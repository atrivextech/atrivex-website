import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/locale/locale_controller.dart';
import '../../core/scope/app_scope.dart';

/// First screen: pick one of the five languages. Labels are in each language's own script,
/// and the prompt is shown in all five, because we don't know the user's language yet.
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  static const _prompts = [
    'ನಿಮ್ಮ ಭಾಷೆಯನ್ನು ಆರಿಸಿ',
    'अपनी भाषा चुनें',
    'Choose your language',
    'உங்கள் மொழியைத் தேர்ந்தெடுக்கவும்',
    'మీ భాషను ఎంచుకోండి',
  ];

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).locale;
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
          children: [
            Icon(Icons.balance, size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            for (final p in _prompts)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(p, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
              ),
            const SizedBox(height: 24),
            for (final code in supportedLanguageCodes)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: FilledButton.tonal(
                  key: ValueKey('lang-$code'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(60)),
                  onPressed: () async {
                    await controller.choose(code);
                    if (context.mounted) context.go('/');
                  },
                  child: Text(nativeLanguageNames[code]!, style: const TextStyle(fontSize: 22)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
