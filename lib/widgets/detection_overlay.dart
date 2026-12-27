import 'package:material_ui/material_ui.dart';
import 'package:object_detection/object_detection.dart';

class DetectionOverlay extends StatelessWidget {
  final List<DetectedObject> detections;
  final bool isFrontCamera;

  const DetectionOverlay({
    super.key,
    required this.detections,
    this.isFrontCamera = false,
  });

  @override
  Widget build(BuildContext context) {
    if (detections.isEmpty) {
      return const SizedBox.expand();
    }

    final imageSize = detections.first.originalSize;

    if (imageSize.width <= 0 || imageSize.height <= 0) {
      return const SizedBox.expand();
    }

    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: ObjectCameraDetectionPainter(
            detections: detections,
            imageSize: imageSize,
            mirrorHorizontally: isFrontCamera,
            showLabels: true,
            boundingBoxThickness: 3.5,
            labelFontSize: 14,
            labelTextColor: Colors.white,
          ),
        ),
      ),
    );
  }
}
