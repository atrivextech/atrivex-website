import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/generated/app_localizations.dart';

/// Optional app lock (fingerprint / face / phone PIN), because the phone is often shared at home
/// and the app holds farmers' financial records. Locks on start and when the app returns from background.
class AppLock extends StatefulWidget {
  const AppLock({super.key, required this.child});
  final Widget child;

  static const _key = 'app_lock_enabled';

  static Future<bool> isEnabled() async {
    try {
      return (await SharedPreferences.getInstance()).getBool(_key) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Turning it on asks for authentication once, so a user can't lock themselves out by accident.
  static Future<bool> setEnabled(bool on, String reason) async {
    if (on) {
      final auth = LocalAuthentication();
      if (!await auth.isDeviceSupported()) return false;
      if (!await auth.authenticate(localizedReason: reason)) return false;
    }
    await (await SharedPreferences.getInstance()).setBool(_key, on);
    return true;
  }

  @override
  State<AppLock> createState() => _AppLockState();
}

class _AppLockState extends State<AppLock> with WidgetsBindingObserver {
  bool _locked = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppLock.isEnabled().then((on) {
      if (on && mounted) setState(() => _locked = true);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.paused || _checking) return;
    AppLock.isEnabled().then((on) {
      if (on && mounted) setState(() => _locked = true);
    });
  }

  Future<void> _unlock() async {
    final l = AppLocalizations.of(context);
    setState(() => _checking = true);
    try {
      final ok = await LocalAuthentication().authenticate(localizedReason: l.unlockReason, persistAcrossBackgrounding: true);
      if (ok && mounted) setState(() => _locked = false);
    } catch (_) {
      // Stay locked; the user can try again.
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_locked) return widget.child;
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ClipRRect(borderRadius: BorderRadius.circular(24), child: Image.asset('assets/branding/icon.png', width: 96)),
          const SizedBox(height: 24),
          FilledButton.icon(onPressed: _checking ? null : _unlock, icon: const Icon(Icons.fingerprint), label: Text(l.unlock)),
        ]),
      ),
    );
  }
}
