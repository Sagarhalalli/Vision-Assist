
import 'dart:math' as math;

import 'package:object_detection/object_detection.dart';

class DistanceEstimate {
  final double meters;
  final String label;

  const DistanceEstimate({
    required this.meters,
    required this.label,
  });
}

class ObjectDistanceService {
  // Approximate horizontal camera field of view.
  final double horizontalFovDegrees;

  ObjectDistanceService({
    this.horizontalFovDegrees = 65.0,
  }) : assert(
          horizontalFovDegrees > 0 &&
              horizontalFovDegrees < 180,
        );

  // Approximate real-world object widths in metres.
  static const Map<String, double> _objectWidths = {
    'person': 0.45,
    'car': 1.80,
    'truck': 2.40,
    'bus': 2.50,
    'bicycle': 0.60,
    'motorcycle': 0.80,
    'motorbike': 0.80,
    'chair': 0.45,
    'dog': 0.35,
    'cat': 0.22,
    'bottle': 0.07,
    'cup': 0.09,
    'backpack': 0.30,
    'handbag': 0.25,
    'suitcase': 0.45,
    'laptop': 0.32,
    'cell phone': 0.075,
    'tv': 1.00,
    'dining table': 1.20,
    'bench': 1.20,
  };

  DistanceEstimate? estimate(DetectedObject object) {
    final category = object.categoryName.toLowerCase().trim();

    final realWidth = _objectWidths[category];

    // Return null for unsupported objects.
    if (realWidth == null) return null;

    // Validate detection confidence.
    if (!object.score.isFinite ||
        object.score < 0.45 ||
        object.score > 1.0) {
      return null;
    }

    final boxWidth = object.boundingBox.width;
    final imageWidth = object.originalSize.width;

    // Validate image dimensions.
    if (!boxWidth.isFinite ||
        !imageWidth.isFinite ||
        boxWidth <= 0 ||
        imageWidth <= 0 ||
        boxWidth > imageWidth) {
      return null;
    }

    // Calculate approximate camera focal length.
    final focalLengthPixels = imageWidth /
        (2 *
            math.tan(
              horizontalFovDegrees * math.pi / 360,
            ));

    // Estimate distance from apparent object width.
    final distance = (realWidth * focalLengthPixels) / boxWidth;

    // Reject unrealistic estimates.
    if (!distance.isFinite ||
        distance < 0.1 ||
        distance > 30) {
      return null;
    }

    return DistanceEstimate(
      meters: distance,
      label: _formatDistance(distance),
    );
  }

  // Format distance in centimetres or metres.
  String _formatDistance(double meters) {
    if (meters < 1) {
      return '${(meters * 100).round()} cm';
    }

    return '${meters.toStringAsFixed(1)} m';
  }
}
