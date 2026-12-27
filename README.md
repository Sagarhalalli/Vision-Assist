# Vision Assist

![Vision Assist banner](docs/banner.svg)

A Flutter accessibility assistant that uses the phone camera and voice to help users understand their surroundings.

> **Safety notice:** Distance estimates from a single camera are approximate and uncalibrated, and object detection only recognises the classes its model supports. Vision Assist is not a reliable navigation or collision-avoidance tool and does not replace a cane or other mobility aid.

## Features

- Live object detection with an on-screen overlay
- Approximate distance estimates for detected objects
- Obstacle warnings (nearby and critical)
- Text reading (OCR)
- Scene description
- Voice commands and spoken feedback
- Speech and accessibility settings

## How It Works

```mermaid
flowchart LR
    C[Camera] --> D[Object detection] --> E[Distance estimate] --> A[Obstacle alert] --> S[Spoken feedback]
    C --> O[Text reading] --> S
    C --> N[Scene description] --> S
    V[Voice command] --> M[AssistantViewModel] --> C
```

<!-- Add screenshots to docs/screenshots/, then remove this comment's opening and closing lines
## Screenshots

<p>
  <img src="docs/screenshots/home.png" width="250" alt="Home screen">
  <img src="docs/screenshots/detection.png" width="250" alt="Live object detection">
  <img src="docs/screenshots/settings.png" width="250" alt="Settings screen">
</p>
-->

## Tech Stack

- Flutter and Dart
- `camera` for the live preview and image stream
- `object_detection` for recognising objects
- `permission_handler` for runtime permissions

## Project Structure

```
lib/
├── main.dart
├── screens/       # Home and settings screens
├── viewmodels/    # AssistantViewModel
├── services/      # Camera, detection, distance, alerts, OCR, scene, speech, settings
└── widgets/       # Detection overlay
```

## Getting Started

You need the Flutter SDK and a phone or emulator with a camera.

```bash
git clone https://github.com/Sagarhalalli/vision_assist.git
cd vision_assist
flutter pub get
flutter run
```

## Permissions

- **Camera:** object detection, text reading and scene description
- **Microphone:** voice commands

## Status

In development.
