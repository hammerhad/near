import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/utils/geohash.dart';
import '../firebase/auth_service.dart';
import '../firebase/firestore_service.dart';
import '../location/location_service.dart';

/// Presence service provider
final presenceServiceProvider = Provider<PresenceService>((ref) {
  final firestore = ref.watch(firestoreServiceProvider);
  final authService = ref.watch(authServiceProvider);
  return PresenceService(firestore, authService);
});

/// Nearby users provider - real-time stream
final nearbyUsersProvider = StreamProvider<List<NearbyUser>>((ref) {
  final presenceService = ref.watch(presenceServiceProvider);
  final position = ref.watch(locationStreamProvider).value;
  final currentUser = ref.watch(currentUserProvider);

  if (position == null || currentUser == null) {
    return Stream.value([]);
  }

  return presenceService.watchNearbyUsers(
    position.latitude,
    position.longitude,
    currentUser.uid,
  );
});

/// Presence update controller
final presenceControllerProvider =
    StateNotifierProvider<PresenceController, PresenceState>((ref) {
  final presenceService = ref.watch(presenceServiceProvider);
  final locationStream = ref.watch(locationStreamProvider);
  final currentUser = ref.watch(currentUserProvider);

  return PresenceController(
    presenceService,
    locationStream.value,
    currentUser?.uid,
  );
});

/// Nearby user model
class NearbyUser {
  final String uid;
  final String name;
  final int age;
  final String? photoUrl;
  final String? bio;
  final double distance;
  final DateTime lastActiveAt;
  final bool hasPriorityBoost;

  const NearbyUser({
    required this.uid,
    required this.name,
    required this.age,
    this.photoUrl,
    this.bio,
    required this.distance,
    required this.lastActiveAt,
    this.hasPriorityBoost = false,
  });

  /// Check if user is still active (within 45 seconds)
  bool get isActive {
    final now = DateTime.now();
    return now.difference(lastActiveAt).inSeconds <= 45;
  }

  factory NearbyUser.fromFirestore(
    Map<String, dynamic> data,
    String uid,
    double distance,
  ) {
    final profile = data['profileSnapshot'] as Map<String, dynamic>? ?? {};
    final lastActiveAt = data['lastActiveAt'] as Timestamp?;
    final boostUntil = data['visibilityBoostUntil'] as Timestamp?;

    return NearbyUser(
      uid: uid,
      name: profile['name'] ?? 'Unknown',
      age: profile['age'] ?? 0,
      photoUrl: profile['photoUrl'],
      bio: profile['bio'],
      distance: distance,
      lastActiveAt: lastActiveAt?.toDate() ?? DateTime.now(),
      hasPriorityBoost: boostUntil != null &&
          boostUntil.toDate().isAfter(DateTime.now()),
    );
  }
}

/// Presence state
class PresenceState {
  final bool isActive;
  final DateTime? lastUpdate;
  final String? error;

  const PresenceState({
    this.isActive = false,
    this.lastUpdate,
    this.error,
  });

  PresenceState copyWith({
    bool? isActive,
    DateTime? lastUpdate,
    String? error,
  }) {
    return PresenceState(
      isActive: isActive ?? this.isActive,
      lastUpdate: lastUpdate ?? this.lastUpdate,
      error: error,
    );
  }
}

/// Presence controller
class PresenceController extends StateNotifier<PresenceState> {
  final PresenceService _presenceService;
  Position? _lastPosition;
  final String? _uid;
  Timer? _updateTimer;

  PresenceController(
    this._presenceService,
    Position? initialPosition,
    this._uid,
  ) : super(const PresenceState()) {
    _lastPosition = initialPosition;
    if (_uid != null && initialPosition != null) {
      _startPresenceUpdates();
    }
  }

  void updatePosition(Position position) {
    _lastPosition = position;
    _updatePresence();
  }

  void _startPresenceUpdates() {
    // Update presence every 3 seconds
    _updateTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _updatePresence();
    });
    _updatePresence();
  }

  Future<void> _updatePresence() async {
    if (_uid == null || _lastPosition == null) return;

    try {
      await _presenceService.updatePresence(
        _uid!,
        _lastPosition!.latitude,
        _lastPosition!.longitude,
      );

      state = state.copyWith(
        isActive: true,
        lastUpdate: DateTime.now(),
        error: null,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> goOffline() async {
    _updateTimer?.cancel();
    if (_uid != null) {
      await _presenceService.removePresence(_uid!);
    }
    state = const PresenceState(isActive: false);
  }

  Future<void> enablePriorityBoost(Duration duration) async {
    if (_uid == null) return;
    await _presenceService.enablePriorityBoost(_uid!, duration);
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    if (_uid != null) {
      _presenceService.removePresence(_uid!);
    }
    super.dispose();
  }
}

/// Presence service for real-time location sharing
class PresenceService {
  final FirestoreService _firestore;
  final AuthService _authService;

  // Radius in meters (strictly 20-25m)
  static const double maxRadius = 25.0;
  static const double minRadius = 20.0;

  // Geohash precision for ~20-25m queries
  static const int geohashPrecision = 8;

  PresenceService(this._firestore, this._authService);

  /// Update user's presence with current location
  Future<void> updatePresence(
    String uid,
    double latitude,
    double longitude,
  ) async {
    final geohash = GeoHash.encode(latitude, longitude, precision: geohashPrecision);

    // Get user profile for snapshot
    final userDoc = await _firestore.getUser(uid);
    final userData = userDoc.data();

    await _firestore.updatePresence(uid, {
      'lat': latitude,
      'lng': longitude,
      'geohash': geohash,
      'profileSnapshot': {
        'name': userData?['name'] ?? 'Unknown',
        'age': userData?['age'] ?? 0,
        'photoUrl': userData?['photoUrl'],
        'bio': userData?['bio'],
      },
    });
  }

  /// Remove user's presence
  Future<void> removePresence(String uid) async {
    await _firestore.removePresence(uid);
  }

  /// Enable priority visibility boost
  Future<void> enablePriorityBoost(String uid, Duration duration) async {
    final boostUntil = DateTime.now().add(duration);
    await _firestore.presence.doc(uid).update({
      'visibilityBoostUntil': Timestamp.fromDate(boostUntil),
    });
  }

  /// Watch nearby users in real-time
  Stream<List<NearbyUser>> watchNearbyUsers(
    double latitude,
    double longitude,
    String currentUid,
  ) async* {
    final currentGeohash =
        GeoHash.encode(latitude, longitude, precision: geohashPrecision);

    // Get all neighboring geohashes for complete coverage
    final neighbors = GeoHash.getNeighbors(currentGeohash);

    // Create streams for each geohash region
    final streams = neighbors.map((hash) {
      final bounds = GeoHash.getQueryBounds(hash);
      return _firestore.watchNearbyPresence(bounds.start, bounds.end);
    }).toList();

    // Combine all streams
    await for (final _ in Stream.periodic(const Duration(seconds: 1))) {
      try {
        // Fetch all nearby presence docs
        final allDocs = <DocumentSnapshot<Map<String, dynamic>>>[];

        for (final hash in neighbors) {
          final bounds = GeoHash.getQueryBounds(hash);
          final snapshot = await _firestore.presence
              .where('geohash', isGreaterThanOrEqualTo: bounds.start)
              .where('geohash', isLessThan: bounds.end)
              .get();
          allDocs.addAll(snapshot.docs);
        }

        // Get sent signals to filter out
        final sentSignals = await _firestore.getSentSignalUids(currentUid);

        // Filter and process users
        final nearbyUsers = <NearbyUser>[];
        final now = DateTime.now();
        final cutoffTime = now.subtract(const Duration(seconds: 45));

        for (final doc in allDocs) {
          // Skip self
          if (doc.id == currentUid) continue;

          // Skip users we've already signaled
          if (sentSignals.contains(doc.id)) continue;

          final data = doc.data();
          if (data == null) continue;

          final lastActiveAt = data['lastActiveAt'] as Timestamp?;
          if (lastActiveAt == null) continue;

          // Skip stale users (inactive for > 45 seconds)
          if (lastActiveAt.toDate().isBefore(cutoffTime)) continue;

          final userLat = data['lat'] as double?;
          final userLng = data['lng'] as double?;
          if (userLat == null || userLng == null) continue;

          // Calculate exact distance
          final distance = GeoDistance.haversine(
            latitude,
            longitude,
            userLat,
            userLng,
          );

          // Strictly enforce 25m radius
          if (distance > maxRadius) continue;

          nearbyUsers.add(NearbyUser.fromFirestore(data, doc.id, distance));
        }

        // Sort by priority boost first, then by distance
        nearbyUsers.sort((a, b) {
          if (a.hasPriorityBoost && !b.hasPriorityBoost) return -1;
          if (!a.hasPriorityBoost && b.hasPriorityBoost) return 1;
          return a.distance.compareTo(b.distance);
        });

        yield nearbyUsers;
      } catch (e) {
        debugPrint('Error watching nearby users: $e');
        yield [];
      }
    }
  }

  /// Get nearby users once (non-streaming)
  Future<List<NearbyUser>> getNearbyUsers(
    double latitude,
    double longitude,
    String currentUid,
  ) async {
    final currentGeohash =
        GeoHash.encode(latitude, longitude, precision: geohashPrecision);
    final neighbors = GeoHash.getNeighbors(currentGeohash);

    final allDocs = <DocumentSnapshot<Map<String, dynamic>>>[];

    for (final hash in neighbors) {
      final bounds = GeoHash.getQueryBounds(hash);
      final snapshot = await _firestore.presence
          .where('geohash', isGreaterThanOrEqualTo: bounds.start)
          .where('geohash', isLessThan: bounds.end)
          .get();
      allDocs.addAll(snapshot.docs);
    }

    final sentSignals = await _firestore.getSentSignalUids(currentUid);
    final nearbyUsers = <NearbyUser>[];
    final cutoffTime = DateTime.now().subtract(const Duration(seconds: 45));

    for (final doc in allDocs) {
      if (doc.id == currentUid) continue;
      if (sentSignals.contains(doc.id)) continue;

      final data = doc.data();
      if (data == null) continue;

      final lastActiveAt = data['lastActiveAt'] as Timestamp?;
      if (lastActiveAt == null ||
          lastActiveAt.toDate().isBefore(cutoffTime)) continue;

      final userLat = data['lat'] as double?;
      final userLng = data['lng'] as double?;
      if (userLat == null || userLng == null) continue;

      final distance = GeoDistance.haversine(
        latitude,
        longitude,
        userLat,
        userLng,
      );

      if (distance > maxRadius) continue;

      nearbyUsers.add(NearbyUser.fromFirestore(data, doc.id, distance));
    }

    nearbyUsers.sort((a, b) {
      if (a.hasPriorityBoost && !b.hasPriorityBoost) return -1;
      if (!a.hasPriorityBoost && b.hasPriorityBoost) return 1;
      return a.distance.compareTo(b.distance);
    });

    return nearbyUsers;
  }
}
