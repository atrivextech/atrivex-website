import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/config/plans.dart';

int _int(Object? v) => v is int ? v : (v is num ? v.round() : 0);
String _str(Object? v) => v is String ? v : '';
String? _strN(Object? v) => v is String && v.isNotEmpty ? v : null;

class Mandi {
  Mandi(this.id, this.data);
  final String id;
  final Map<String, dynamic> data;

  String get name => _str(data['name']);
  String get district => _str(data['district']);
  String get state => _str(data['state']);
  String? get gstin => _strN(data['gstin']);
  String? get village => _strN(data['village']);
  List<String> get crops => ((data['crops'] as List?) ?? const []).cast<String>();
  SubscriptionState get subscription => SubscriptionState.fromMap((data['subscription'] as Map?)?.cast<String, dynamic>());
  Map<String, dynamic> get settings => (data['settings'] as Map?)?.cast<String, dynamic>() ?? {};
  Map<String, dynamic> get interest => (settings['interest'] as Map?)?.cast<String, dynamic>() ?? {};
  List<Map<String, dynamic>> get deductions =>
      ((settings['deductions'] as List?) ?? const []).map((e) => (e as Map).cast<String, dynamic>()).toList();
  int get activeFarmers => _int((data['counts'] as Map?)?['activeFarmers']);
}

class Member {
  Member(this.uid, this.data);
  final String uid;
  final Map<String, dynamic> data;
  String get role => _str(data['role']);
  String get name => _str(data['name']);
  String get phone => _str(data['phone']);
  bool can(String permission) => role == 'owner' || ((data['permissions'] as Map?)?[permission] == true);
}

class Farmer {
  Farmer(this.id, this.data);
  final String id;
  final Map<String, dynamic> data;

  factory Farmer.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) => Farmer(d.id, d.data() ?? {});

  String get name => _str(data['name']);
  String get phone => _str(data['phone']);
  String get village => _str(data['village']);
  String? get locale => _strN(data['locale']);
  int get balancePaise => _int(data['balancePaise']);
  bool get active => data['status'] != 'archived';
  List<Map<String, dynamic>> get ids => ((data['ids'] as List?) ?? const []).map((e) => (e as Map).cast<String, dynamic>()).toList();
  Map<String, dynamic>? get guarantor => (data['guarantor'] as Map?)?.cast<String, dynamic>();
}

class LedgerEntry {
  LedgerEntry(this.id, this.data);
  final String id;
  final Map<String, dynamic> data;

  factory LedgerEntry.fromMap(Map<String, dynamic> m) => LedgerEntry(_str(m['id']), m);

  String get type => _str(data['type']);
  String get direction => _str(data['direction']);
  int get amountPaise => _int(data['amountPaise']);
  String get dayKey => _str(data['dayKey']);
  String get mode => _str(data['mode']);
  String? get note => _strN(data['note']);
  int get balanceAfterPaise => _int(data['balanceAfterPaise']);
  String get ack => data['ack'] is Map ? _str((data['ack'] as Map)['status']) : _str(data['ack']);
  bool get reversed => _strN(data['reversedBy']) != null;
  bool get isDebit => direction == 'debit';
}

class InterestSummary {
  InterestSummary(this.data);
  final Map<String, dynamic> data;
  int get principalPaise => _int(data['principalPaise']);
  int get postedInterestPaise => _int(data['postedInterestPaise']);
  int get accruedInterestPaise => _int(data['accruedInterestPaise']);
  int get chargesPaise => _int(data['chargesPaise']);
  int get creditPaise => _int(data['creditPaise']);
  int get payoffPaise => _int(data['payoffPaise']);
}

class Statement {
  Statement(this.data);
  final Map<String, dynamic> data;
  InterestSummary get interest => InterestSummary((data['interest'] as Map).cast<String, dynamic>());
  List<LedgerEntry> get entries =>
      ((data['entries'] as List?) ?? const []).map((e) => LedgerEntry.fromMap((e as Map).cast<String, dynamic>())).toList();
  String get asOf => _str(data['asOf']);
}

class Delivery {
  Delivery(this.id, this.data);
  final String id;
  final Map<String, dynamic> data;
  factory Delivery.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) => Delivery(d.id, d.data() ?? {});

  String get farmerId => _str(data['farmerId']);
  String get farmerName => _str(data['farmerName']);
  String get cropId => _str(data['cropId']);
  String get dayKey => _str(data['dayKey']);
  bool get settled => _strN(data['settlementEntryId']) != null;
  int get netAmountPaise => _int(data['netAmountPaise']);
  int get grossAmountPaise => _int(data['grossAmountPaise']);
  int get totalDeductionsPaise => _int(data['totalDeductionsPaise']);
  int get totalBags => _int(data['totalBags']);
  int get totalNetGrams => _int(data['totalNetGrams']);
  int get balanceAfterPaise => _int(data['balanceAfterPaise']);
  List<Map<String, dynamic>> get lines => ((data['lines'] as List?) ?? const []).map((e) => (e as Map).cast<String, dynamic>()).toList();
  List<Map<String, dynamic>> get deductions =>
      ((data['deductions'] as List?) ?? const []).map((e) => (e as Map).cast<String, dynamic>()).toList();
}

class Grade {
  const Grade(this.id, this.names);
  final String id;
  final Map<String, String> names;
  String label(String locale) => names[locale] ?? names['en'] ?? id;
}

class CropTemplate {
  CropTemplate(this.data);
  final Map<String, dynamic> data;
  String get id => _str(data['id']);
  String name(String locale) {
    final n = (data['names'] as Map?)?.cast<String, dynamic>() ?? {};
    return _str(n[locale] ?? n['en'] ?? id);
  }

  double get defaultTareKgPerBag => ((data['packaging'] as Map?)?['defaultTareKgPerBag'] as num?)?.toDouble() ?? 0;
  List<Grade> get grades => ((data['grades'] as List?) ?? const [])
      .map((g) => Grade(_str((g as Map)['id']), ((g['names'] as Map?) ?? const {}).map((k, v) => MapEntry('$k', '$v'))))
      .toList();
}
