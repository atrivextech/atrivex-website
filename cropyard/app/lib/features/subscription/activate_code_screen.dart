import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../core/config/brand.dart';
import '../../core/config/plans.dart';
import '../../core/scope/app_scope.dart';
import '../../l10n/generated/app_localizations.dart';
import '../more/modules.dart';

/// "Have an activation code?" — codes are bought outside the app (UPI/bank transfer to
/// Atrivex, or through a reseller). There is deliberately no buy button or payment link here
/// (app-store payment rules); the screen only compares plans and redeems a code.
///
/// On iOS the code field is hidden entirely: App Store guideline 3.1.1 does not allow unlocking
/// features with license keys inside the app. iOS users see their current plan, which follows their
/// account (codes are redeemed on Android or by Atrivex support).
class ActivateCodeScreen extends StatefulWidget {
  const ActivateCodeScreen({super.key});

  @override
  State<ActivateCodeScreen> createState() => _ActivateCodeScreenState();
}

class _ActivateCodeScreenState extends State<ActivateCodeScreen> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _errorText(AppLocalizations l, String code) => switch (code) {
        'CODE_INVALID' => l.errCodeInvalid,
        'CODE_ALREADY_USED' => l.errCodeUsed,
        'CODE_EXPIRED' => l.errCodeExpired,
        'CODE_REVOKED' => l.errCodeRevoked,
        'PREMIUM_ACTIVE' => l.errPremiumActive,
        _ => l.errGeneric,
      };

  Future<void> _redeem() async {
    final l = AppLocalizations.of(context);
    final scope = AppScope.of(context);
    final mandiId = scope.mandiId.value;
    if (!scope.firebaseReady || mandiId == null) {
      setState(() => _message = l.firebaseNotConfigured);
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final result = await FirebaseFunctions.instanceFor(region: Brand.functionsRegion)
          .httpsCallable('redeemActivationCode')
          .call<Map<String, dynamic>>({'mandiId': mandiId, 'code': _controller.text});
      final data = result.data;
      final plan = PlanId.values.firstWhere((p) => p.name == data['plan'], orElse: () => PlanId.free);
      final until = DateTime.fromMillisecondsSinceEpoch(data['validUntil'] as int);
      scope.subscription.value = SubscriptionState(plan: plan, validUntil: until);
      if (!mounted) return;
      setState(() => _message = l.codeActivated(
            planName(l, plan),
            DateFormat.yMMMd(Localizations.localeOf(context).languageCode).format(until),
          ));
    } on FirebaseFunctionsException catch (e) {
      setState(() => _message = e.code == 'resource-exhausted' ? l.errTooManyAttempts : _errorText(l, e.message ?? ''));
    } catch (_) {
      setState(() => _message = l.errGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.activatePlan)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _CurrentPlan(),
          const SizedBox(height: 16),
          if (defaultTargetPlatform == TargetPlatform.iOS) ...[
            Text(l.planManagedOutside),
          ] else ...[
          Text(l.haveActivationCode, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\- ]')),
              LengthLimitingTextInputFormatter(24),
            ],
            decoration: InputDecoration(hintText: l.enterCode, prefixIcon: const Icon(Icons.vpn_key_outlined)),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _busy ? null : _redeem, child: Text(l.activate)),
          if (_message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!)),
          ],
          const SizedBox(height: 24),
          for (final id in [PlanId.basic, PlanId.premium]) _PlanCard(plan: plans[id]!),
        ],
      ),
    );
  }
}

class _CurrentPlan extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ValueListenableBuilder<SubscriptionState>(
      valueListenable: AppScope.of(context).subscription,
      builder: (context, sub, _) {
        final now = DateTime.now();
        final eff = sub.effective(now);
        final until = sub.trialDaysLeft(now) != null ? sub.trialEndsAt : sub.validUntil;
        return Card(
          child: ListTile(
            leading: const Icon(Icons.workspace_premium_outlined),
            title: Text('${l.currentPlan}: ${planName(l, eff.plan)}'),
            subtitle: until == null ? null : Text(l.validUntil(DateFormat.yMMMd(Localizations.localeOf(context).languageCode).format(until))),
          ),
        );
      },
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan});

  final Plan plan;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final limits = plan.limits;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(planName(l, plan.id), style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('• ${l.planLimitFarmers(limits.activeFarmers)}'),
            Text('• ${l.planLimitStaff(limits.staff)}'),
            Text('• ${limits.crops == null ? l.planCropsUnlimited : l.planCropsOne}'),
          ],
        ),
      ),
    );
  }
}
