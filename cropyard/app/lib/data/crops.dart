import 'dart:convert';

import 'package:flutter/services.dart';

import 'models.dart';

/// Crop templates bundled with the app (same files as data/crops, also seeded to Firestore).
class Crops {
  Crops._();
  static const ids = ['arecanut', 'coffee', 'pepper', 'copra', 'dry_chilli', 'turmeric'];
  static final Map<String, CropTemplate> _cache = {};

  static Future<CropTemplate> load(String id) async {
    final cached = _cache[id];
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/crops/${ids.contains(id) ? id : 'arecanut'}.json');
    return _cache[id] = CropTemplate((jsonDecode(raw) as Map).cast<String, dynamic>());
  }

  static Future<List<CropTemplate>> all() => Future.wait(ids.map(load));
}
