import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Firestore service provider
final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  return FirestoreService(FirebaseFirestore.instance);
});

/// Firestore service for database operations
class FirestoreService {
  final FirebaseFirestore _firestore;

  FirestoreService(this._firestore);

  FirebaseFirestore get instance => _firestore;

  // Collection references
  CollectionReference<Map<String, dynamic>> get users =>
      _firestore.collection('users');

  CollectionReference<Map<String, dynamic>> get presence =>
      _firestore.collection('presence');

  CollectionReference<Map<String, dynamic>> get signals =>
      _firestore.collection('signals');

  CollectionReference<Map<String, dynamic>> get matches =>
      _firestore.collection('matches');

  CollectionReference<Map<String, dynamic>> get chats =>
      _firestore.collection('chats');

  CollectionReference<Map<String, dynamic>> get audioMemes =>
      _firestore.collection('audioMemes');

  // User operations
  Future<void> createUser(String uid, Map<String, dynamic> data) async {
    await users.doc(uid).set({
      ...data,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    await users.doc(uid).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> getUser(String uid) async {
    return await users.doc(uid).get();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchUser(String uid) {
    return users.doc(uid).snapshots();
  }

  // Presence operations
  Future<void> updatePresence(String uid, Map<String, dynamic> data) async {
    await presence.doc(uid).set({
      ...data,
      'lastActiveAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> removePresence(String uid) async {
    await presence.doc(uid).delete();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchNearbyPresence(
    String geohash,
    String endGeohash,
  ) {
    return presence
        .where('geohash', isGreaterThanOrEqualTo: geohash)
        .where('geohash', isLessThan: endGeohash)
        .snapshots();
  }

  // Signal operations
  Future<String> createSignal(Map<String, dynamic> data) async {
    final doc = await signals.add({
      ...data,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchIncomingSignals(String uid) {
    return signals
        .where('toUid', isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> updateSignalStatus(String signalId, String status) async {
    await signals.doc(signalId).update({
      'status': status,
      'respondedAt': FieldValue.serverTimestamp(),
    });
  }

  // Match operations
  Future<String> createMatch(String uid1, String uid2) async {
    final matchId = _generateMatchId(uid1, uid2);
    await matches.doc(matchId).set({
      'participants': [uid1, uid2],
      'createdAt': FieldValue.serverTimestamp(),
    });
    return matchId;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchMatches(String uid) {
    return matches
        .where('participants', arrayContains: uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Chat operations
  CollectionReference<Map<String, dynamic>> getChatMessages(String matchId) {
    return chats.doc(matchId).collection('messages');
  }

  Future<void> sendMessage(
    String matchId,
    String senderId,
    Map<String, dynamic> message,
  ) async {
    await chats.doc(matchId).collection('messages').add({
      ...message,
      'senderId': senderId,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Update last message in match
    await matches.doc(matchId).update({
      'lastMessage': message['text'] ?? '[Voice meme]',
      'lastMessageAt': FieldValue.serverTimestamp(),
      'lastSenderId': senderId,
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchMessages(String matchId) {
    return chats
        .doc(matchId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  // Blocked users
  Future<void> blockUser(String uid, String blockedUid) async {
    await users.doc(uid).collection('blocked').doc(blockedUid).set({
      'blockedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<List<String>> getBlockedUsers(String uid) async {
    final snapshot = await users.doc(uid).collection('blocked').get();
    return snapshot.docs.map((doc) => doc.id).toList();
  }

  // Sent signals tracking (to prevent resending)
  Future<void> recordSentSignal(String fromUid, String toUid) async {
    await users.doc(fromUid).collection('sentSignals').doc(toUid).set({
      'sentAt': FieldValue.serverTimestamp(),
    });
  }

  Future<bool> hasSentSignalTo(String fromUid, String toUid) async {
    final doc =
        await users.doc(fromUid).collection('sentSignals').doc(toUid).get();
    return doc.exists;
  }

  Future<Set<String>> getSentSignalUids(String uid) async {
    final snapshot = await users.doc(uid).collection('sentSignals').get();
    return snapshot.docs.map((doc) => doc.id).toSet();
  }

  // Helper methods
  String _generateMatchId(String uid1, String uid2) {
    final sorted = [uid1, uid2]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }

  // Batch operations
  WriteBatch batch() => _firestore.batch();

  // Transaction operations
  Future<T> runTransaction<T>(
    Future<T> Function(Transaction transaction) updateFunction,
  ) {
    return _firestore.runTransaction(updateFunction);
  }
}
