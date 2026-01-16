import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

/// Location permission status provider
final locationPermissionProvider =
    StateNotifierProvider<LocationPermissionNotifier, LocationPermissionState>(
        (ref) {
  return LocationPermissionNotifier();
});

/// Location stream provider - high accuracy, foreground only
final locationStreamProvider = StreamProvider<Position?>((ref) {
  final permissionState = ref.watch(locationPermissionProvider);
  if (!permissionState.isGranted) {
    return Stream.value(null);
  }
  return ref.watch(locationServiceProvider).getLocationStream();
});

/// Current position provider
final currentPositionProvider = FutureProvider<Position?>((ref) async {
  final permissionState = ref.watch(locationPermissionProvider);
  if (!permissionState.isGranted) return null;
  return ref.watch(locationServiceProvider).getCurrentPosition();
});

/// Location service provider
final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

/// Location permission state
class LocationPermissionState {
  final bool isGranted;
  final bool isPermanentlyDenied;
  final bool isLoading;

  const LocationPermissionState({
    this.isGranted = false,
    this.isPermanentlyDenied = false,
    this.isLoading = true,
  });

  LocationPermissionState copyWith({
    bool? isGranted,
    bool? isPermanentlyDenied,
    bool? isLoading,
  }) {
    return LocationPermissionState(
      isGranted: isGranted ?? this.isGranted,
      isPermanentlyDenied: isPermanentlyDenied ?? this.isPermanentlyDenied,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// Location permission notifier
class LocationPermissionNotifier extends StateNotifier<LocationPermissionState> {
  LocationPermissionNotifier() : super(const LocationPermissionState()) {
    checkPermission();
  }

  Future<void> checkPermission() async {
    state = state.copyWith(isLoading: true);

    final status = await Permission.locationWhenInUse.status;

    state = LocationPermissionState(
      isGranted: status.isGranted,
      isPermanentlyDenied: status.isPermanentlyDenied,
      isLoading: false,
    );
  }

  Future<bool> requestPermission() async {
    state = state.copyWith(isLoading: true);

    final status = await Permission.locationWhenInUse.request();

    state = LocationPermissionState(
      isGranted: status.isGranted,
      isPermanentlyDenied: status.isPermanentlyDenied,
      isLoading: false,
    );

    return status.isGranted;
  }

  Future<void> openSettings() async {
    await openAppSettings();
  }
}

/// Location service for GPS operations
class LocationService {
  static const LocationSettings _locationSettings = LocationSettings(
    accuracy: LocationAccuracy.high,
    distanceFilter: 2, // 2 meters movement threshold
  );

  /// Get current position
  Future<Position?> getCurrentPosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return null;
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
    } catch (e) {
      debugPrint('Error getting current position: $e');
      return null;
    }
  }

  /// Get location stream with high accuracy
  /// Updates every ~2-5 seconds or 2-5 meters
  Stream<Position> getLocationStream() {
    return Geolocator.getPositionStream(
      locationSettings: _locationSettings,
    ).handleError((error) {
      debugPrint('Location stream error: $error');
    });
  }

  /// Calculate distance between two points in meters
  double calculateDistance(
    double startLat,
    double startLng,
    double endLat,
    double endLng,
  ) {
    return Geolocator.distanceBetween(startLat, startLng, endLat, endLng);
  }

  /// Check if location services are enabled
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Open location settings
  Future<bool> openLocationSettings() async {
    return await Geolocator.openLocationSettings();
  }
}

/// Position extension for convenience
extension PositionExtension on Position {
  /// Check if this position is within radius of another position
  bool isWithinRadius(Position other, double radiusMeters) {
    final distance = Geolocator.distanceBetween(
      latitude,
      longitude,
      other.latitude,
      other.longitude,
    );
    return distance <= radiusMeters;
  }

  /// Get distance to another position in meters
  double distanceTo(Position other) {
    return Geolocator.distanceBetween(
      latitude,
      longitude,
      other.latitude,
      other.longitude,
    );
  }
}
