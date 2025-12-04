import 'package:flutter/material.dart';
import 'package:camera/camera.dart';

import '../../services/logger_service.dart';

class CameraPreviewWidget extends StatefulWidget {
  final void Function(CameraController) onReady;
  final Function(Exception)? onError;

  const CameraPreviewWidget({
    required this.onReady,
    this.onError,
    super.key,
  });

  @override
  State<CameraPreviewWidget> createState() => _CameraPreviewWidgetState();
}

class _CameraPreviewWidgetState extends State<CameraPreviewWidget> {
  CameraController? controller;
  bool _isInitializing = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        throw Exception('No cameras found on this device');
      }

      // البحث عن الكاميرا الأمامية أولاً
      CameraDescription selectedCamera;
      try {
        selectedCamera = cameras.firstWhere(
              (cam) => cam.lensDirection == CameraLensDirection.front,
        );
      } catch (_) {
        // إذا لم توجد كاميرا أمامية، استخدم الأولى
        selectedCamera = cameras.first;
      }

      controller = CameraController(
        selectedCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await controller!.initialize();

      if (mounted) {
        setState(() {
          _isInitializing = false;
        });
      }

      widget.onReady(controller!);
      AppLogger.i('Camera initialized successfully');
    } on CameraException catch (e) {
      _handleCameraError(e);
    } catch (e, s) {
      _handleCameraError(Exception('Camera initialization failed: $e'));
      AppLogger.e('Camera initialization error', e, s);
    }
  }

  void _handleCameraError(Exception error) {
    if (mounted) {
      setState(() {
        _isInitializing = false;
        _errorMessage = error.toString();
      });
    }

    if (widget.onError != null) {
      widget.onError!(error);
    }

    AppLogger.e('Camera error', error);
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_errorMessage != null) {
      return Container(
        color: Colors.black,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.videocam_off, size: 50, color: Colors.white),
              const SizedBox(height: 16),
              Text(
                'Camera Error',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _initCamera,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_isInitializing || controller == null || !controller!.value.isInitialized) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Colors.white),
              SizedBox(height: 16),
              Text(
                'Initializing Camera...',
                style: TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      color: Colors.black,
      child: CameraPreview(controller!),
    );
  }
}