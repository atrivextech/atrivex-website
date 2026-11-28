import 'package:cloud_firestore/cloud_firestore.dart';

import 'models.dart';

/// Read side: Firestore streams scoped to one mandi. Writes that touch money go through [Api].
class Repo {
  Repo(this.mandiId);
  final String mandiId;

  /// Tests and the store-screenshot renderer swap in a fake Firestore here.
  static FirebaseFirestore? debugDb;
  static FirebaseFirestore get db => debugDb ?? FirebaseFirestore.instance;
  DocumentReference<Map<String, dynamic>> get mandiRef => db.doc('mandis/$mandiId');
  CollectionReference<Map<String, dynamic>> col(String name) => mandiRef.collection(name);

  Stream<Mandi> mandi() => mandiRef.snapshots().map((d) => Mandi(d.id, d.data() ?? {}));

  Stream<List<Farmer>> farmers({bool includeArchived = false}) => col('farmers')
      .orderBy('name')
      .snapshots()
      .map((s) => s.docs.map(Farmer.fromDoc).where((f) => includeArchived || f.active).toList());

  Stream<Farmer> farmer(String id) => col('farmers').doc(id).snapshots().map(Farmer.fromDoc);

  Stream<List<LedgerEntry>> todayEntries(String dayKey) => col('ledger')
      .where('dayKey', isEqualTo: dayKey)
      .snapshots()
      .map((s) => s.docs.map((d) => LedgerEntry(d.id, d.data())).toList());

  Stream<List<Delivery>> deliveries({String? farmerId}) {
    Query<Map<String, dynamic>> q = col('deliveries');
    if (farmerId != null) q = q.where('farmerId', isEqualTo: farmerId);
    return q.orderBy('dayKey', descending: true).limit(200).snapshots().map((s) => s.docs.map(Delivery.fromDoc).toList());
  }

  Stream<Delivery> delivery(String id) => col('deliveries').doc(id).snapshots().map(Delivery.fromDoc);

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> list(String collection, {String orderBy = 'createdAt', bool descending = true, int limit = 300}) =>
      col(collection).orderBy(orderBy, descending: descending).limit(limit).snapshots().map((s) => s.docs);

  Stream<List<Member>> members() => col('members').snapshots().map((s) => s.docs.map((d) => Member(d.id, d.data())).toList());

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> pendingInvites() => db
      .collection('invites')
      .where('mandiId', isEqualTo: mandiId)
      .where('status', isEqualTo: 'pending')
      .snapshots()
      .map((s) => s.docs);

  Future<void> add(String collection, Map<String, dynamic> data, {required String uid}) =>
      col(collection).add({...data, 'createdBy': uid, 'createdAt': FieldValue.serverTimestamp()});

  Future<void> update(String collection, String id, Map<String, dynamic> data, {required String uid}) =>
      col(collection).doc(id).update({...data, 'updatedBy': uid, 'updatedAt': FieldValue.serverTimestamp()});

  Future<void> updateMandi(Map<String, dynamic> data, {required String uid}) =>
      mandiRef.update({...data, 'updatedBy': uid, 'updatedAt': FieldValue.serverTimestamp()});

  Future<void> updateFarmer(String id, Map<String, dynamic> data, {required String uid}) =>
      col('farmers').doc(id).update({...data, 'updatedBy': uid, 'updatedAt': FieldValue.serverTimestamp()});
}
