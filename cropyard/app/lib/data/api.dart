import 'package:cloud_functions/cloud_functions.dart';
import 'package:uuid/uuid.dart';

import '../core/config/brand.dart';
import '../l10n/generated/app_localizations.dart';

/// Thin wrapper over the Cloud Functions. Every money or plan-limited change goes through here.
class Api {
  Api._();
  static final instance = Api._();
  static const _uuid = Uuid();

  FirebaseFunctions get _fn => FirebaseFunctions.instanceFor(region: Brand.functionsRegion);

  static String newId() => _uuid.v4().replaceAll('-', '');

  Future<Map<String, dynamic>> call(String name, Map<String, dynamic> data) async {
    final res = await _fn.httpsCallable(name).call<Object?>(data);
    final d = res.data;
    return d is Map ? d.cast<String, dynamic>() : <String, dynamic>{};
  }

  Future<String> createMandi(Map<String, dynamic> d) async => (await call('createMandi', d))['mandiId'] as String;
  Future<String> addFarmer(Map<String, dynamic> d) async => (await call('addFarmer', d))['farmerId'] as String;
  Future<void> setFarmerStatus(String mandiId, String farmerId, String status) =>
      call('setFarmerStatus', {'mandiId': mandiId, 'farmerId': farmerId, 'status': status});
  Future<Map<String, dynamic>> postLedgerEntry(Map<String, dynamic> d) => call('postLedgerEntry', d);
  Future<Map<String, dynamic>> settleDelivery(String mandiId, String deliveryId) =>
      call('settleDelivery', {'mandiId': mandiId, 'deliveryId': deliveryId, 'clientEntryId': newId()});
  Future<Map<String, dynamic>> farmerStatement(String mandiId, String farmerId) =>
      call('farmerStatement', {'mandiId': mandiId, 'farmerId': farmerId});
  Future<void> respondToEntry(String mandiId, String entryId, String decision, {String? note}) =>
      call('respondToEntry', {'mandiId': mandiId, 'entryId': entryId, 'decision': decision, 'note': ?note});
  Future<Map<String, dynamic>> claimAccess() => call('claimAccess', {});
  Future<void> inviteStaff(Map<String, dynamic> d) => call('inviteStaff', d);
  Future<void> removeStaff(String mandiId, {String? uid, String? inviteId}) =>
      call('removeStaff', {'mandiId': mandiId, 'uid': ?uid, 'inviteId': ?inviteId});
  Future<Map<String, dynamic>> closeDay(String mandiId, {bool dryRun = false}) => call('closeDay', {'mandiId': mandiId, 'dryRun': dryRun});
  Future<Map<String, dynamic>> importFarmers(String mandiId, List<Map<String, dynamic>> rows) =>
      call('importFarmers', {'mandiId': mandiId, 'rows': rows});
  Future<String> upsertBuyer(Map<String, dynamic> d) async => (await call('upsertBuyer', d))['buyerId'] as String;
  Future<void> recordSale(Map<String, dynamic> d) => call('recordSale', {...d, 'clientSaleId': newId()});
  Future<void> recordBuyerPayment(Map<String, dynamic> d) => call('recordBuyerPayment', {...d, 'clientPaymentId': newId()});
  Future<Map<String, dynamic>> redeemActivationCode(String mandiId, String code) =>
      call('redeemActivationCode', {'mandiId': mandiId, 'code': code});
  Future<void> deleteAccount() => call('deleteAccount', {});

  /// Turns a function error into a message in the user's language.
  static String message(AppLocalizations l, Object e) {
    if (e is FirebaseFunctionsException) {
      final m = e.message ?? '';
      if (m.startsWith('FARMER_LIMIT:')) return l.errFarmerLimit(int.tryParse(m.split(':').last) ?? 0);
      if (m.startsWith('STAFF_LIMIT:')) return l.errStaffLimit(int.tryParse(m.split(':').last) ?? 0);
      if (m.startsWith('NOT_ENOUGH_STOCK')) return l.errNotEnoughStock;
      if (m.startsWith('PLAN_FEATURE')) return l.upgradeToUnlock(l.planPremium);
      switch (m) {
        case 'PLAN_EXPIRED':
          return l.errPlanExpired;
        case 'DAY_CLOSED':
          return l.errDayClosed;
        case 'CODE_INVALID':
          return l.errCodeInvalid;
        case 'CODE_ALREADY_USED':
          return l.errCodeUsed;
        case 'CODE_EXPIRED':
          return l.errCodeExpired;
        case 'CODE_REVOKED':
          return l.errCodeRevoked;
        case 'PREMIUM_ACTIVE':
          return l.errPremiumActive;
      }
      if (e.code == 'resource-exhausted') return l.errTooManyAttempts;
      if (e.code == 'invalid-argument' || e.code == 'already-exists' || e.code == 'failed-precondition') return m;
    }
    return l.errGeneric;
  }
}
