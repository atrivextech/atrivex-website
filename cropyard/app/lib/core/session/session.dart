import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/api.dart';
import '../../data/models.dart';
import '../../data/outbox.dart';
import '../../data/repo.dart';
import '../config/plans.dart';

class FarmerLink {
  const FarmerLink(this.mandiId, this.farmerId, this.mandiName);
  final String mandiId;
  final String farmerId;
  final String mandiName;
}

/// Who is signed in, which mandi they work in, their role and the mandi's plan.
/// Drives navigation (login → onboarding → owner app or farmer app).
class Session extends ChangeNotifier {
  Session({required this.firebaseReady});

  final bool firebaseReady;

  /// For screens built before sign-in existed; kept in sync with [mandi].
  final subscription = ValueNotifier<SubscriptionState>(
    SubscriptionState(plan: PlanId.free, trialEndsAt: DateTime.now().add(const Duration(days: 30))),
  );
  final mandiIdNotifier = ValueNotifier<String?>(null);

  User? user;
  bool loading = false;
  List<String> mandiIds = const [];
  List<FarmerLink> farmerLinks = const [];
  Mandi? mandi;
  Member? member;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSub;
  StreamSubscription<Mandi>? _mandiSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _memberSub;
  StreamSubscription<String>? _tokenSub;

  String? get mandiId => mandiIdNotifier.value;
  String get uid => user?.uid ?? _debugUid ?? '';
  String? _debugUid;
  Repo? get repo => mandiId == null ? null : Repo(mandiId!);
  bool get isStaffApp => mandiIds.isNotEmpty;
  bool get isFarmerApp => mandiIds.isEmpty && farmerLinks.isNotEmpty;
  bool can(String permission) => member?.can(permission) ?? false;
  bool has(Feature f) => subscription.value.has(f, DateTime.now());
  bool get readOnly => subscription.value.effective(DateTime.now()).mode == AccessMode.readOnly;

  /// Tests and the store-screenshot renderer: act as a signed-in member of [mandi] without Firebase Auth.
  @visibleForTesting
  void debugSignIn({required String uid, required Mandi mandi, required Member member}) {
    _debugUid = uid;
    mandiIds = [mandi.id];
    this.mandi = mandi;
    this.member = member;
    mandiIdNotifier.value = mandi.id;
    subscription.value = mandi.subscription;
    notifyListeners();
  }

  Future<void> start() async {
    if (!firebaseReady) return;
    await Outbox.instance.start();
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onUser);
  }

  Future<void> _onUser(User? u) async {
    await _userSub?.cancel();
    await _mandiSub?.cancel();
    await _memberSub?.cancel();
    user = u;
    mandi = null;
    member = null;
    mandiIds = const [];
    farmerLinks = const [];
    mandiIdNotifier.value = null;
    if (u == null) {
      loading = false;
      notifyListeners();
      return;
    }
    loading = true;
    notifyListeners();
    try {
      await Api.instance.claimAccess();
    } catch (e) {
      debugPrint('claimAccess failed: $e');
    }
    _userSub = Repo.db.doc('users/${u.uid}').snapshots().listen((d) async {
      final data = d.data() ?? {};
      mandiIds = ((data['mandiIds'] as List?) ?? const []).cast<String>();
      farmerLinks = ((data['farmerLinks'] as List?) ?? const [])
          .map((e) => (e as Map).cast<String, dynamic>())
          .map((m) => FarmerLink('${m['mandiId']}', '${m['farmerId']}', '${m['mandiName'] ?? ''}'))
          .toList();
      if (mandiIds.isNotEmpty && (mandiId == null || !mandiIds.contains(mandiId))) {
        final prefs = await SharedPreferences.getInstance();
        final saved = prefs.getString('mandiId');
        await selectMandi(saved != null && mandiIds.contains(saved) ? saved : mandiIds.first);
      }
      loading = false;
      notifyListeners();
    });
    unawaited(_registerPush(u.uid));
  }

  Future<void> selectMandi(String id) async {
    await _mandiSub?.cancel();
    await _memberSub?.cancel();
    mandiIdNotifier.value = id;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('mandiId', id);
    final r = Repo(id);
    _mandiSub = r.mandi().listen((m) {
      mandi = m;
      subscription.value = m.subscription;
      notifyListeners();
    });
    _memberSub = r.col('members').doc(uid).snapshots().listen((d) {
      member = d.exists ? Member(d.id, d.data() ?? {}) : null;
      notifyListeners();
    });
  }

  /// After creating a mandi the user doc updates by itself; this just makes the switch immediate.
  Future<void> refresh() async {
    final u = user;
    if (u != null) await _onUser(u);
  }

  Future<void> _registerPush(String uid) async {
    try {
      final m = FirebaseMessaging.instance;
      await m.requestPermission();
      // Token arrives (and refreshes) on onRegistered after register().
      _tokenSub ??= m.onRegistered.listen((token) {
        Repo.db.doc('users/$uid').set({
          'fcmTokens': FieldValue.arrayUnion([token]),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });
      await m.register();
    } catch (e) {
      debugPrint('push registration skipped: $e');
    }
  }

  Future<void> saveLocale(String code) async {
    if (user == null) return;
    await Repo.db.doc('users/$uid').set({'locale': code, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
  }

  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('mandiId');
    await FirebaseAuth.instance.signOut();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _userSub?.cancel();
    _mandiSub?.cancel();
    _memberSub?.cancel();
    _tokenSub?.cancel();
    subscription.dispose();
    mandiIdNotifier.dispose();
    super.dispose();
  }
}
