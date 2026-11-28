import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';

/// Sign-in with mobile number + OTP. One method for owners, staff and farmers (no passwords, no
/// third-party sign-in), which suits rural users and keeps App Store review simple.
class PhoneLoginScreen extends StatefulWidget {
  const PhoneLoginScreen({super.key});

  @override
  State<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends State<PhoneLoginScreen> {
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  String? _verificationId;
  int? _resendToken;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _otp.dispose();
    super.dispose();
  }

  String get _e164 => '+91${_phone.text.replaceAll(RegExp(r'\D'), '')}';

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(_phone.text.replaceAll(RegExp(r'\D'), ''))) {
      setState(() => _error = l.invalidPhone);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: _e164,
      forceResendingToken: _resendToken,
      verificationCompleted: (cred) async {
        // Android can read the SMS automatically.
        await FirebaseAuth.instance.signInWithCredential(cred);
      },
      verificationFailed: (e) => setState(() {
        _busy = false;
        _error = e.message ?? l.errGeneric;
      }),
      codeSent: (id, token) => setState(() {
        _busy = false;
        _verificationId = id;
        _resendToken = token;
      }),
      codeAutoRetrievalTimeout: (id) => _verificationId = id,
    );
  }

  Future<void> _verify() async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await FirebaseAuth.instance.signInWithCredential(
        PhoneAuthProvider.credential(verificationId: _verificationId!, smsCode: _otp.text.trim()),
      );
    } on FirebaseAuthException {
      setState(() => _error = l.wrongOtp);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final codeSent = _verificationId != null;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
          children: [
            Center(child: ClipRRect(borderRadius: BorderRadius.circular(28), child: Image.asset('assets/branding/icon.png', width: 112))),
            const SizedBox(height: 16),
            Text(l.appName, textAlign: TextAlign.center, style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
            Text(l.tagline, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 32),
            Text(l.loginTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              enabled: !codeSent,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
              decoration: InputDecoration(labelText: l.mobile, prefixText: '+91 '),
            ),
            if (codeSent) ...[
              const SizedBox(height: 12),
              Text(l.otpSentTo('+91 ${_phone.text}')),
              const SizedBox(height: 8),
              TextField(
                controller: _otp,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                decoration: InputDecoration(labelText: l.enterOtp),
                style: const TextStyle(fontSize: 24, letterSpacing: 8),
              ),
            ],
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: theme.colorScheme.error))),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _busy ? null : (codeSent ? _verify : _send),
              child: _busy ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2)) : Text(codeSent ? l.verify : l.sendOtp),
            ),
            if (codeSent)
              TextButton(
                onPressed: _busy ? null : () => setState(() => _verificationId = null),
                child: Text(l.edit),
              ),
          ],
        ),
      ),
    );
  }
}
