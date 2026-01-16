import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/firebase/auth_service.dart';
import '../../../services/firebase/firestore_service.dart';

/// Signal service provider
final signalServiceProvider = Provider<SignalService>((ref) {
  final firestore = ref.watch(firestoreServiceProvider);
  final authService = ref.watch(authServiceProvider);
  return SignalService(firestore, authService);
});

/// Incoming signals provider
final incomingSignalsProvider = StreamProvider<List<Signal>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value([]);

  return ref.watch(signalServiceProvider).watchIncomingSignals(user.uid);
});

/// Sent signals count provider
final sentSignalsCountProvider = FutureProvider<int>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return 0;

  final sentUids =
      await ref.read(firestoreServiceProvider).getSentSignalUids(user.uid);
  return sentUids.length;
});

/// Signal model
class Signal {
  final String id;
  final String fromUid;
  final String toUid;
  final String status; // pending, accepted, ignored
  final DateTime createdAt;
  final DateTime? respondedAt;
  final DateTime? scheduledFor;
  final String? memeId;
  final Map<String, dynamic>? senderProfile;

  Signal({
    required this.id,
    required this.fromUid,
    required this.toUid,
    required this.status,
    required this.createdAt,
    this.respondedAt,
    this.scheduledFor,
    this.memeId,
    this.senderProfile,
  });

  factory Signal.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return Signal(
      id: doc.id,
      fromUid: data['fromUid'] as String,
      toUid: data['toUid'] as String,
      status: data['status'] as String,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      respondedAt: data['respondedAt'] != null
          ? (data['respondedAt'] as Timestamp).toDate()
          : null,
      scheduledFor: data['scheduledFor'] != null
          ? (data['scheduledFor'] as Timestamp).toDate()
          : null,
      memeId: data['memeId'] as String?,
      senderProfile: data['senderProfile'] as Map<String, dynamic>?,
    );
  }

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';
  bool get isIgnored => status == 'ignored';
}

/// Signal service
class SignalService {
  final FirestoreService _firestore;
  final AuthService _authService;

  SignalService(this._firestore, this._authService);

  /// Send a signal to a user
  Future<void> sendSignal({
    required String toUid,
    int? delayMinutes,
    String? memeId,
  }) async {
    final fromUid = _authService.currentUser?.uid;
    if (fromUid == null) throw Exception('Not authenticated');

    // Check if already sent
    final alreadySent = await _firestore.hasSentSignalTo(fromUid, toUid);
    if (alreadySent) throw Exception('Already sent signal to this user');

    // Get sender profile for snapshot
    final senderDoc = await _firestore.getUser(fromUid);
    final senderData = senderDoc.data();

    final signalData = {
      'fromUid': fromUid,
      'toUid': toUid,
      'status': 'pending',
      'memeId': memeId,
      'senderProfile': {
        'name': senderData?['name'] ?? 'Unknown',
        'age': senderData?['age'] ?? 0,
        'photoUrl': senderData?['photoUrl'],
      },
    };

    if (delayMinutes != null) {
      signalData['scheduledFor'] =
          Timestamp.fromDate(DateTime.now().add(Duration(minutes: delayMinutes)));
    }

    // Check if the target has also sent us a signal (instant match)
    final theirSignal = await _firestore.signals
        .where('fromUid', isEqualTo: toUid)
        .where('toUid', isEqualTo: fromUid)
        .where('status', isEqualTo: 'pending')
        .get();

    if (theirSignal.docs.isNotEmpty) {
      // Instant match!
      await _createMatch(fromUid, toUid);
      // Update their signal to accepted
      await _firestore.updateSignalStatus(theirSignal.docs.first.id, 'accepted');
    } else {
      // Create the signal
      await _firestore.createSignal(signalData);
    }

    // Record that we sent a signal
    await _firestore.recordSentSignal(fromUid, toUid);
  }

  /// Watch incoming signals
  Stream<List<Signal>> watchIncomingSignals(String uid) {
    return _firestore.watchIncomingSignals(uid).map((snapshot) {
      return snapshot.docs.map((doc) => Signal.fromFirestore(doc)).toList();
    });
  }

  /// Accept a signal
  Future<void> acceptSignal(String signalId, String fromUid) async {
    final toUid = _authService.currentUser?.uid;
    if (toUid == null) throw Exception('Not authenticated');

    await _firestore.updateSignalStatus(signalId, 'accepted');
    await _createMatch(fromUid, toUid);
  }

  /// Ignore a signal
  Future<void> ignoreSignal(String signalId) async {
    await _firestore.updateSignalStatus(signalId, 'ignored');
  }

  /// Create a match between two users
  Future<String> _createMatch(String uid1, String uid2) async {
    return await _firestore.createMatch(uid1, uid2);
  }
}
