import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/firebase/auth_service.dart';
import '../../../services/firebase/firestore_service.dart';

/// Chat service provider
final chatServiceProvider = Provider<ChatService>((ref) {
  final firestore = ref.watch(firestoreServiceProvider);
  final authService = ref.watch(authServiceProvider);
  return ChatService(firestore, authService);
});

/// Matches provider
final matchesProvider = StreamProvider<List<Match>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value([]);

  return ref.watch(chatServiceProvider).watchMatches(user.uid);
});

/// Messages provider for a specific match
final messagesProvider =
    StreamProvider.family<List<Message>, String>((ref, matchId) {
  return ref.watch(chatServiceProvider).watchMessages(matchId);
});

/// Match model
class Match {
  final String id;
  final List<String> participants;
  final DateTime createdAt;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final String? lastSenderId;
  final Map<String, dynamic>? otherUserProfile;

  Match({
    required this.id,
    required this.participants,
    required this.createdAt,
    this.lastMessage,
    this.lastMessageAt,
    this.lastSenderId,
    this.otherUserProfile,
  });

  factory Match.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
    String currentUid,
    Map<String, dynamic>? otherProfile,
  ) {
    final data = doc.data()!;
    return Match(
      id: doc.id,
      participants: List<String>.from(data['participants'] ?? []),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      lastMessage: data['lastMessage'] as String?,
      lastMessageAt: data['lastMessageAt'] != null
          ? (data['lastMessageAt'] as Timestamp).toDate()
          : null,
      lastSenderId: data['lastSenderId'] as String?,
      otherUserProfile: otherProfile,
    );
  }

  String getOtherUid(String currentUid) {
    return participants.firstWhere((uid) => uid != currentUid);
  }
}

/// Message model
class Message {
  final String id;
  final String senderId;
  final String? text;
  final String? memeId;
  final DateTime createdAt;
  final String type; // text, meme

  Message({
    required this.id,
    required this.senderId,
    this.text,
    this.memeId,
    required this.createdAt,
    required this.type,
  });

  factory Message.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return Message(
      id: doc.id,
      senderId: data['senderId'] as String,
      text: data['text'] as String?,
      memeId: data['memeId'] as String?,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      type: data['type'] as String? ?? 'text',
    );
  }

  bool isMe(String currentUid) => senderId == currentUid;
}

/// Chat service
class ChatService {
  final FirestoreService _firestore;
  final AuthService _authService;

  ChatService(this._firestore, this._authService);

  /// Watch all matches for a user
  Stream<List<Match>> watchMatches(String uid) {
    return _firestore.watchMatches(uid).asyncMap((snapshot) async {
      final matches = <Match>[];

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final participants = List<String>.from(data['participants'] ?? []);
        final otherUid = participants.firstWhere((id) => id != uid);

        // Get other user's profile
        final otherUserDoc = await _firestore.getUser(otherUid);
        final otherProfile = otherUserDoc.data();

        matches.add(Match.fromFirestore(doc, uid, otherProfile));
      }

      // Sort by last message time
      matches.sort((a, b) {
        final aTime = a.lastMessageAt ?? a.createdAt;
        final bTime = b.lastMessageAt ?? b.createdAt;
        return bTime.compareTo(aTime);
      });

      return matches;
    });
  }

  /// Watch messages for a match
  Stream<List<Message>> watchMessages(String matchId) {
    return _firestore.watchMessages(matchId).map((snapshot) {
      return snapshot.docs.map((doc) => Message.fromFirestore(doc)).toList();
    });
  }

  /// Send a text message
  Future<void> sendTextMessage(String matchId, String text) async {
    final uid = _authService.currentUser?.uid;
    if (uid == null) throw Exception('Not authenticated');

    await _firestore.sendMessage(matchId, uid, {
      'text': text,
      'type': 'text',
    });
  }

  /// Send a meme message
  Future<void> sendMemeMessage(String matchId, String memeId) async {
    final uid = _authService.currentUser?.uid;
    if (uid == null) throw Exception('Not authenticated');

    await _firestore.sendMessage(matchId, uid, {
      'memeId': memeId,
      'type': 'meme',
    });
  }
}
