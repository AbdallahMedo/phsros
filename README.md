Pharos Authentication System

A Flutter-based mobile application that provides secure user authentication using both Fingerprint Recognition and Face Recognition.
This project was developed as part of a coursework project at Pharos University in Alexandria (PUA).


🔐 Fingerprint Authentication

Implemented using the Android Biometric Prompt API, providing:

Fast and secure authentication

Support for fingerprint and system-provided biometric methods

A dedicated service (biometric_service.dart) to handle all fingerprint operations

👤 Face Recognition

Face recognition was implemented using a combination of:

TensorFlow Lite (FaceNet model — facenet.tflite)

OpenCV-based preprocessing

MediaPipe Face Detection (optional for improvements)

The system extracts face embeddings and compares them for high-accuracy user identification.


📂 Project Structure

The project is organized as shown in the following structure:

lib/
├── models/
│    └── user_model.dart
├── presentation/
│    ├── screens/
│    │     ├── fingerprint_screen.dart
│    │     ├── home_screen.dart
│    │     ├── register_screen.dart
│    │     └── verify_screen.dart
│    └── widgets/
├── services/
│    ├── biometric_service.dart
│    ├── facenet_service.dart
│    ├── logger_service.dart
│    └── storage_service.dart
└── main.dart
assets/
├── images/logo.png
└── models/facenet.tflite

👥 Development Team

This project was created by the Students Team — Pharos University in Alexandria:

| Name                        | University Email                                    |
| --------------------------- | --------------------------------------------------- |
| **Asmaa Reda**              | [202302036@pua.edu.eg](mailto:202302036@pua.edu.eg) |
| **Hager Mahmoud**           | [202303727@pua.edu.eg](mailto:202303727@pua.edu.eg) |
| **Heba Atef Farouk**        | [202301959@pua.edu.eg](mailto:202301959@pua.edu.eg) |
| **Dalia Mahmoud**           | [202303181@pua.edu.eg](mailto:202303181@pua.edu.eg) |
| **Mariem Adel**             | [202303361@pua.edu.eg](mailto:202303361@pua.edu.eg) |
| **Donia Sayed Ahmed**       | [202303000@pua.edu.eg](mailto:202303000@pua.edu.eg) |
| **Hala Mahmoud Mahdy**      | [202301887@pua.edu.eg](mailto:202301887@pua.edu.eg) |
| **Nour Osama Hassan Hefny** | [202301336@pua.edu.eg](mailto:202301336@pua.edu.eg) |
| **Sondos Alaa**             | [202302031@pua.edu.eg](mailto:202302031@pua.edu.eg) |


🚀 Getting Started

This project serves as a starting point for building biometric authentication apps using Flutter.

Useful Flutter resources:

Write your first Flutter app

Flutter Cookbook

For full documentation:
https://docs.flutter.dev/