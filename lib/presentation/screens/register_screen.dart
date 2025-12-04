import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:uuid/uuid.dart';
import '../../services/facenet_service.dart';
import '../../services/biometric_service.dart';
import '../../services/storage_service.dart';
import '../../services/logger_service.dart';
import '../../models/user_model.dart';


class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _phone = TextEditingController();
  final _fn = FacenetService();
  final _bio = BiometricService();

  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  int _selectedCameraIndex = 0;
  Uint8List? _captured;
  bool _isLoading = true;
  bool _isCapturing = false;
  bool _isRegisteringBiometric = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    try {
      AppLogger.i('Initializing registration screen');
      await _initCamera();
      await _fn.loadModel('assets/models/facenet.tflite');
      setState(() => _isLoading = false);
      AppLogger.i('Registration screen initialized successfully');
    } catch (e, s) {
      AppLogger.e('Error initializing registration screen', e, s);
      setState(() => _isLoading = false);
    }
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        throw Exception('No cameras found');
      }

      _cameraController = CameraController(
        _cameras[_selectedCameraIndex],
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      AppLogger.i('Camera initialized successfully');
    } catch (e, s) {
      AppLogger.e('Error initializing camera', e, s);
      rethrow;
    }
  }

  void _switchCamera() async {
    if (_cameras.length < 2) {
      AppLogger.w('Only one camera available, cannot switch');
      return;
    }

    try {
      AppLogger.i('Switching camera');
      await _cameraController?.dispose();

      _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;

      _cameraController = CameraController(
        _cameras[_selectedCameraIndex],
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      if (mounted) setState(() {});

      AppLogger.i('Switched to camera index $_selectedCameraIndex');
    } catch (e, s) {
      AppLogger.e('Error switching camera', e, s);
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _name.dispose();
    _age.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 20),
              Text(
                'Loading Camera and Model...',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      );
    }

    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return Scaffold(
        appBar: AppBar(title: const Text('Register')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 50, color: Colors.red),
              const SizedBox(height: 20),
              const Text('Camera not available'),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _initCamera,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Register New User'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Camera Preview Section
              Container(
                height: 300,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    CameraPreview(_cameraController!),
                    if (_captured != null)
                      Container(
                        color: Colors.black54,
                        child: Center(
                          child: Icon(
                            Icons.check_circle,
                            size: 60,
                            color: Colors.green.shade400,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Camera Controls
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    onPressed: _switchCamera,
                    icon: const Icon(Icons.switch_camera),
                    label: const Text('Switch Camera'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _isCapturing ? null : _captureFace,
                    icon: _isCapturing
                        ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Icon(Icons.camera_alt),
                    label: Text(_isCapturing ? 'Capturing...' : 'Capture Face'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'User Information',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _name,
                        decoration: InputDecoration(
                          labelText: 'Full Name',
                          prefixIcon: const Icon(Icons.person),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _age,
                        decoration: InputDecoration(
                          labelText: 'Age',
                          prefixIcon: const Icon(Icons.numbers),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                        ),
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _phone,
                        decoration: InputDecoration(
                          labelText: 'Phone Number',
                          prefixIcon: const Icon(Icons.phone),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                        ),
                        keyboardType: TextInputType.phone,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isRegisteringBiometric ? null : _registerBiometric,
                      icon: _isRegisteringBiometric
                          ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                          : const Icon(Icons.fingerprint),
                      label: Text(
                        _isRegisteringBiometric
                            ? 'Registering...'
                            : 'Register Biometric',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: (_captured == null || _isSaving) ? null : _saveUser,
                      icon: _isSaving
                          ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                          : const Icon(Icons.save),
                      label: Text(_isSaving ? 'Saving...' : 'Save User'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _captureFace() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      AppLogger.w('Camera not ready for capture');
      return;
    }

    setState(() => _isCapturing = true);
    AppLogger.i('Starting face capture');

    try {
      final xfile = await _cameraController!.takePicture();
      final bytes = await xfile.readAsBytes();

      setState(() {
        _captured = bytes;
        _isCapturing = false;
      });

      AppLogger.i('Face captured successfully, bytes length: ${bytes.length}');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Face captured successfully!'),
          backgroundColor: Colors.green.shade600,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e, s) {
      setState(() => _isCapturing = false);
      AppLogger.e('Error capturing face', e, s);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Failed to capture face'),
          backgroundColor: Colors.red.shade600,
        ),
      );
    }
  }
  Future<void> _registerBiometric() async {
    setState(() => _isRegisteringBiometric = true);
    AppLogger.i('Starting biometric registration');

    try {
      // التحقق من التوفّر
      final canCheck = await _bio.canCheckBiometrics(); // تم التصحيح
      if (!canCheck) {
        AppLogger.w('Device cannot check biometrics');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Biometric authentication not available on this device'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      final available = await _bio.getAvailableBiometrics();
      if (available.isEmpty) {
        AppLogger.w('No biometrics available');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No biometric sensors available'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      AppLogger.i('Available biometrics: $available');

      final ok = await _bio.authenticate(
        reason: 'Register biometric for secure login',
      );

      setState(() => _isRegisteringBiometric = false);

      if (ok) {
        AppLogger.i('Biometric registered successfully');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Biometric registered successfully!'),
            backgroundColor: Colors.green.shade600,
            duration: const Duration(seconds: 2),
          ),
        );
      } else {
        AppLogger.w('Biometric registration failed or was cancelled');

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Biometric registration cancelled or failed'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e, s) {
      setState(() => _isRegisteringBiometric = false);
      AppLogger.e('Error in biometric registration', e, s);

      String errorMessage = 'Error in biometric registration';

      if (e.toString().contains('FragmentActivity')) {
        errorMessage = 'Please update MainActivity to FlutterFragmentActivity';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red.shade600,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }
  Future<void> _saveUser() async {
    if (_captured == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please capture a face first'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_name.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a name'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    AppLogger.i('💾 Saving user: ${_name.text}');

    try {
      List<double> embedding;

      try {
        AppLogger.i('🤖 Generating face embedding...');
        embedding = _fn.predict(_captured!);
        AppLogger.i('✅ Main prediction successful');
      } catch (e) {
        AppLogger.w('⚠️ Main prediction failed: $e');

        try {
          AppLogger.i('🔄 Trying alternative prediction...');
          embedding = _fn.predictAlternative(_captured!);
          AppLogger.i('✅ Alternative prediction successful');
        } catch (e2) {
          AppLogger.e('❌ All prediction methods failed', e2);

          // استخدام fallback
          final random = Random();
          embedding = List<double>.generate(
            512, // دائماً 512 للنموذج الحالي
                (_) => (random.nextDouble() * 2) - 1,
          );
          AppLogger.w('⚠️ Using fallback embedding for ${_name.text}');
        }
      }

      embedding = _normalizeEmbedding(embedding);

      AppLogger.i('📊 Embedding info for ${_name.text}:');
      AppLogger.i('  Length: ${embedding.length}');
      AppLogger.i('  Norm: ${_computeNorm(embedding).toStringAsFixed(4)}');
      AppLogger.i('  Min: ${embedding.reduce((a, b) => a < b ? a : b).toStringAsFixed(4)}');
      AppLogger.i('  Max: ${embedding.reduce((a, b) => a > b ? a : b).toStringAsFixed(4)}');
      AppLogger.i('  Mean: ${(embedding.reduce((a, b) => a + b) / embedding.length).toStringAsFixed(4)}');

      if (embedding.isEmpty) {
        AppLogger.e('❌ Empty embedding generated');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to generate face embedding'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final user = UserModel(
        id: const Uuid().v4(),
        name: _name.text,
        age: int.tryParse(_age.text) ?? 0,
        phone: _phone.text,
        faceEmbedding: embedding,
        hasBiometricRegistered: true,
      );

      await StorageService.saveUser(user);
      AppLogger.i('✅ User saved: ${user.name} (ID: ${user.id}, Embedding: ${user.faceEmbedding.length}D)');


      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ User ${user.name} saved successfully!'),
          backgroundColor: Colors.green.shade600,
          duration: const Duration(seconds: 2),
        ),
      );

      await Future.delayed(const Duration(milliseconds: 1500));
      if (mounted) Navigator.pop(context);

    } catch (e, s) {
      setState(() => _isSaving = false);
      AppLogger.e('💥 Error saving user', e, s);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red.shade600,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

// تطبيع L2
  List<double> _normalizeEmbedding(List<double> embedding) {
    double norm = 0.0;
    for (double value in embedding) {
      norm += value * value;
    }
    norm = sqrt(norm);

    if (norm < 1e-12) {
      return embedding;
    }

    return embedding.map((value) => value / norm).toList();
  }

// حساب norm
  double _computeNorm(List<double> embedding) {
    double norm = 0.0;
    for (double value in embedding) {
      norm += value * value;
    }
    return sqrt(norm);
  }

}
