
import '../services/object_distance_service.dart';

class ObstacleAlertService {
  static const double warningDistance = 1.5;
  static const double criticalDistance = 0.8;
  static const double minimumConfidence = 0.55;

  static const Duration normalCooldown =
      Duration(seconds: 5);

  static const Duration criticalCooldown =
      Duration(seconds: 3);

  DateTime? _lastAlertTime;
  bool _lastAlertWasCritical = false;

  String? checkForWarning({
    required String objectName,
    required double confidence,
    required DistanceEstimate? distance,
  }) {
    final name = objectName.trim();

    // Validate object information.
    if (name.isEmpty ||
        distance == null ||
        !confidence.isFinite ||
        confidence < minimumConfidence ||
        confidence > 1.0 ||
        !distance.meters.isFinite ||
        distance.meters <= 0 ||
        distance.meters > warningDistance) {
      return null;
    }

    final now = DateTime.now();

    final isCritical =
        distance.meters <= criticalDistance;

    if (_lastAlertTime != null) {
      final elapsed =
          now.difference(_lastAlertTime!);

      // Critical warnings can interrupt normal warnings.
      final canInterrupt =
          isCritical && !_lastAlertWasCritical;

      if (!canInterrupt) {
        final cooldown = isCritical
            ? criticalCooldown
            : normalCooldown;

        if (elapsed < cooldown) {
          return null;
        }
      }
    }

    _lastAlertTime = now;
    _lastAlertWasCritical = isCritical;

    // Critical obstacle warning.
    if (isCritical) {
      return 'Warning! $name is very close. Be careful.';
    }

    // Normal obstacle warning.
    return 'Caution. $name detected nearby.';
  }

  // Reset alert history.
  void reset() {
    _lastAlertTime = null;
    _lastAlertWasCritical = false;
  }
}
