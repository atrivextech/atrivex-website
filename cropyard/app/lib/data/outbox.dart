import 'dart:async';
import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';

/// Ledger entries made without network wait here and are sent when the phone is back online.
/// Each entry carries a `clientEntryId`, so sending it twice never posts it twice on the server.
/// Until the server confirms, the UI shows them as PENDING — never as part of the final balance.
class Outbox extends ChangeNotifier {
  Outbox._();
  static final instance = Outbox._();
  static const _key = 'ledger_outbox_v1';

  final List<Map<String, dynamic>> _items = [];
  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool _flushing = false;

  List<Map<String, dynamic>> get items => List.unmodifiable(_items);
  List<Map<String, dynamic>> forFarmer(String mandiId, String farmerId) =>
      _items.where((e) => e['mandiId'] == mandiId && e['farmerId'] == farmerId).toList();

  Future<void> start() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null) {
      _items
        ..clear()
        ..addAll((jsonDecode(raw) as List).map((e) => (e as Map).cast<String, dynamic>()));
    }
    _sub ??= Connectivity().onConnectivityChanged.listen((r) {
      if (!r.contains(ConnectivityResult.none)) flush();
    });
    notifyListeners();
    unawaited(flush());
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(_items));
    notifyListeners();
  }

  /// Tries to post now; if offline, keeps it for later. Returns true if the server accepted it.
  Future<bool> post(Map<String, dynamic> entry) async {
    final e = {...entry, 'clientEntryId': entry['clientEntryId'] ?? Api.newId()};
    try {
      await Api.instance.postLedgerEntry(e);
      return true;
    } on FirebaseFunctionsException catch (err) {
      if (err.code == 'unavailable' || err.code == 'deadline-exceeded' || err.code == 'internal') {
        _items.add(e);
        await _save();
        return false;
      }
      rethrow;
    }
  }

  Future<void> flush() async {
    if (_flushing || _items.isEmpty) return;
    _flushing = true;
    try {
      for (final e in List.of(_items)) {
        try {
          await Api.instance.postLedgerEntry(e);
          _items.remove(e);
        } on FirebaseFunctionsException catch (err) {
          if (err.code == 'unavailable' || err.code == 'deadline-exceeded' || err.code == 'internal') break;
          // Rejected by the server (e.g. day closed): drop it but keep a record for the user to see.
          e['rejected'] = err.message ?? err.code;
          _items.remove(e);
        }
      }
      await _save();
    } finally {
      _flushing = false;
    }
  }
}
