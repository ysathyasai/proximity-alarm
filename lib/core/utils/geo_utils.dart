import 'dart:math';
import 'package:latlong2/latlong.dart';
import '../constants/app_constants.dart';

class GeoUtils {
  static const double earthRadiusMeters = 6371000.0;

  /// Calculates the great-circle distance between two points in meters using the Haversine formula.
  static double calculateDistanceMeters(LatLng start, LatLng end) {
    final double lat1Rad = start.latitude * pi / 180.0;
    final double lat2Rad = end.latitude * pi / 180.0;
    final double deltaLatRad = (end.latitude - start.latitude) * pi / 180.0;
    final double deltaLngRad = (end.longitude - start.longitude) * pi / 180.0;

    final double a = sin(deltaLatRad / 2.0) * sin(deltaLatRad / 2.0) +
        cos(lat1Rad) * cos(lat2Rad) * sin(deltaLngRad / 2.0) * sin(deltaLngRad / 2.0);
    final double c = 2.0 * atan2(sqrt(a), sqrt(1.0 - a));

    return earthRadiusMeters * c;
  }

  /// Calculates initial bearing from start to destination in degrees (0..360).
  static double calculateBearing(LatLng start, LatLng end) {
    final double lat1Rad = start.latitude * pi / 180.0;
    final double lat2Rad = end.latitude * pi / 180.0;
    final double deltaLngRad = (end.longitude - start.longitude) * pi / 180.0;

    final double y = sin(deltaLngRad) * cos(lat2Rad);
    final double x = cos(lat1Rad) * sin(lat2Rad) -
        sin(lat1Rad) * cos(lat2Rad) * cos(deltaLngRad);

    final double radians = atan2(y, x);
    final double degrees = radians * 180.0 / pi;
    return (degrees + 360.0) % 360.0;
  }

  /// Converts bearing degrees (0..360) into a friendly compass cardinal direction (e.g. N, NE, E, SE, S, SW, W, NW).
  static String getCardinalDirection(double degrees) {
    const directions = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    final index = ((degrees + 22.5) % 360 / 45).floor();
    return directions[index % directions.length];
  }

  /// Evaluates whether a new location reading is physically plausible or an inaccurate GPS jump.
  static bool isValidLocationUpdate({
    required LatLng newPosition,
    required double accuracyMeters,
    LatLng? previousPosition,
    DateTime? previousTime,
    DateTime? newTime,
    double maxAccuracyThreshold = AppConstants.maxAcceptableGpsAccuracyMeters,
    double maxSpeedThresholdMetersPerSec = AppConstants.maxPlausibleTransitSpeedMetersPerSec,
  }) {
    // 1. Accuracy check: ignore inaccurate readings
    if (!newPosition.isValid ||
        !accuracyMeters.isFinite ||
        accuracyMeters < 0 ||
        accuracyMeters > maxAccuracyThreshold) {
      return false;
    }

    // If no previous location, this initial fix is acceptable
    if (previousPosition == null || previousTime == null || newTime == null) {
      return true;
    }

    final double timeDiffSeconds =
        newTime.difference(previousTime).inMilliseconds / 1000.0;

    // Reject negative or zero time delta
    if (timeDiffSeconds <= 0.1) {
      return false;
    }

    final double distanceMeters =
        calculateDistanceMeters(previousPosition, newPosition);
    final double impliedSpeed = distanceMeters / timeDiffSeconds;

    // 2. Teleportation / jump check: reject impossible speed jump
    if (impliedSpeed > maxSpeedThresholdMetersPerSec) {
      return false;
    }

    return true;
  }

  /// Determines ETA in minutes based on distance and speed.
  /// Falls back to standard average transit speed if current speed is near 0 (e.g. stopped at a signal).
  static int estimateEtaMinutes({
    required double distanceMeters,
    required double currentSpeedMetersPerSec,
    double defaultSpeedKmh = AppConstants.averageCityTransitSpeedKmh,
  }) {
    if (distanceMeters <= 0) return 0;

    // Convert fallback speed to m/s
    final double defaultSpeedMps = defaultSpeedKmh * (1000.0 / 3600.0);

    // If moving at plausible transit speed (> 2 m/s or 7.2 km/h), use current speed;
    // otherwise use default average city transit speed.
    final double effectiveSpeed =
        (currentSpeedMetersPerSec > 2.0 && currentSpeedMetersPerSec < 70.0)
            ? currentSpeedMetersPerSec
            : defaultSpeedMps;

    final double seconds = distanceMeters / effectiveSpeed;
    return (seconds / 60.0).ceil();
  }

  /// Determines if current location has entered the alert radius.
  static bool isInsideAlertRadius({
    required LatLng currentPosition,
    required LatLng destination,
    required double radiusMeters,
  }) {
    final double distance = calculateDistanceMeters(currentPosition, destination);
    return distance <= radiusMeters;
  }

  /// Determines if alarm should be triggered based on AlertMode:
  /// - AlertMode.fixedRadius: triggers strictly when distance <= radiusMeters
  /// - AlertMode.adaptiveEta: triggers when eta <= prepWindowMinutes (with safety radius fallback)
  /// - AlertMode.combined: triggers on distance radius OR (if useTimerAlert is enabled) on ETA
  static bool shouldTriggerAlarm({
    required double distanceMeters,
    required double radiusMeters,
    required int etaMinutes,
    required int prepWindowMinutes,
    AlertMode alertMode = AlertMode.combined,
    bool useTimerAlert = false,
  }) {
    switch (alertMode) {
      case AlertMode.fixedRadius:
        return distanceMeters <= radiusMeters;

      case AlertMode.adaptiveEta:
        if (etaMinutes > 0 && etaMinutes <= prepWindowMinutes) {
          return true;
        }
        // Safety fallback: if user gets very close (e.g. within 500m or radius), trigger anyway
        final double fallbackRadius = min(radiusMeters, 500.0);
        return distanceMeters <= fallbackRadius;

      case AlertMode.combined:
        // Always trigger when entering the physical destination radius
        if (distanceMeters <= radiusMeters) {
          return true;
        }
        // Trigger on timer only when explicitly enabled by user
        if (useTimerAlert && etaMinutes > 0 && etaMinutes <= prepWindowMinutes) {
          return true;
        }
        return false;
    }
  }

  /// Evaluates whether user is in the early proximity warning zone (e.g. 2x radius away).
  static bool shouldTriggerEarlyWarning({
    required double distanceMeters,
    required double radiusMeters,
    required int etaMinutes,
    required int prepWindowMinutes,
  }) {
    if (distanceMeters <= radiusMeters) return false; // Already in full alert zone
    if (distanceMeters <= radiusMeters * 2.0) return true;
    if (etaMinutes > 0 && etaMinutes <= prepWindowMinutes * 2) return true;
    return false;
  }
}
