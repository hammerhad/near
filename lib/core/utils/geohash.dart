import 'dart:math';

/// Geohash utility for proximity queries
class GeoHash {
  static const String _base32 = '0123456789bcdefghjkmnpqrstuvwxyz';

  /// Encode latitude/longitude to geohash
  static String encode(double latitude, double longitude, {int precision = 9}) {
    double latMin = -90.0, latMax = 90.0;
    double lngMin = -180.0, lngMax = 180.0;

    final buffer = StringBuffer();
    bool isEven = true;
    int bit = 0;
    int ch = 0;

    while (buffer.length < precision) {
      if (isEven) {
        final mid = (lngMin + lngMax) / 2;
        if (longitude >= mid) {
          ch |= 1 << (4 - bit);
          lngMin = mid;
        } else {
          lngMax = mid;
        }
      } else {
        final mid = (latMin + latMax) / 2;
        if (latitude >= mid) {
          ch |= 1 << (4 - bit);
          latMin = mid;
        } else {
          latMax = mid;
        }
      }

      isEven = !isEven;
      if (bit < 4) {
        bit++;
      } else {
        buffer.write(_base32[ch]);
        bit = 0;
        ch = 0;
      }
    }

    return buffer.toString();
  }

  /// Get geohash neighbors for proximity queries
  static List<String> getNeighbors(String geohash) {
    final neighbors = <String>[];
    final precision = geohash.length;

    // Decode center
    final center = decode(geohash);
    if (center == null) return [geohash];

    // Calculate step size based on precision
    final latStep = 180 / pow(2, (precision * 5 / 2).floor());
    final lngStep = 360 / pow(2, (precision * 5 / 2).ceil());

    // Generate 8 neighbors + center
    for (int dlat = -1; dlat <= 1; dlat++) {
      for (int dlng = -1; dlng <= 1; dlng++) {
        final newLat = (center['lat']! + dlat * latStep).clamp(-90.0, 90.0);
        final newLng = _normalizeLng(center['lng']! + dlng * lngStep);
        neighbors.add(encode(newLat, newLng, precision: precision));
      }
    }

    return neighbors.toSet().toList();
  }

  /// Decode geohash to latitude/longitude
  static Map<String, double>? decode(String geohash) {
    if (geohash.isEmpty) return null;

    double latMin = -90.0, latMax = 90.0;
    double lngMin = -180.0, lngMax = 180.0;

    bool isEven = true;

    for (int i = 0; i < geohash.length; i++) {
      final ch = _base32.indexOf(geohash[i].toLowerCase());
      if (ch == -1) return null;

      for (int bit = 4; bit >= 0; bit--) {
        final mask = 1 << bit;
        if (isEven) {
          if ((ch & mask) != 0) {
            lngMin = (lngMin + lngMax) / 2;
          } else {
            lngMax = (lngMin + lngMax) / 2;
          }
        } else {
          if ((ch & mask) != 0) {
            latMin = (latMin + latMax) / 2;
          } else {
            latMax = (latMin + latMax) / 2;
          }
        }
        isEven = !isEven;
      }
    }

    return {
      'lat': (latMin + latMax) / 2,
      'lng': (lngMin + lngMax) / 2,
    };
  }

  /// Get geohash precision for given radius in meters
  static int getPrecisionForRadius(double radiusMeters) {
    // Approximate geohash precision based on radius
    if (radiusMeters <= 0.5) return 12;
    if (radiusMeters <= 5) return 10;
    if (radiusMeters <= 20) return 9;
    if (radiusMeters <= 80) return 8;
    if (radiusMeters <= 600) return 7;
    if (radiusMeters <= 2500) return 6;
    if (radiusMeters <= 20000) return 5;
    if (radiusMeters <= 80000) return 4;
    return 3;
  }

  /// Get query bounds for geohash range query
  static ({String start, String end}) getQueryBounds(String geohash) {
    final end = _incrementGeohash(geohash);
    return (start: geohash, end: end);
  }

  static String _incrementGeohash(String geohash) {
    final chars = geohash.split('');
    for (int i = chars.length - 1; i >= 0; i--) {
      final index = _base32.indexOf(chars[i]);
      if (index < _base32.length - 1) {
        chars[i] = _base32[index + 1];
        return chars.join();
      }
      chars[i] = _base32[0];
    }
    return '~'; // Max value
  }

  static double _normalizeLng(double lng) {
    while (lng < -180) lng += 360;
    while (lng > 180) lng -= 360;
    return lng;
  }
}

/// Haversine distance calculation
class GeoDistance {
  static const double _earthRadius = 6371000; // meters

  /// Calculate distance between two points in meters
  static double haversine(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLng / 2) *
            sin(dLng / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return _earthRadius * c;
  }

  /// Check if point is within radius
  static bool isWithinRadius(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
    double radiusMeters,
  ) {
    return haversine(lat1, lng1, lat2, lng2) <= radiusMeters;
  }

  static double _toRadians(double degrees) => degrees * pi / 180;
}
