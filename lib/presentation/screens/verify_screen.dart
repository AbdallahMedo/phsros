import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../../presentation/widgets/camera_preview_widget.dart';
import '../../services/facenet_service.dart';
import '../../services/storage_service.dart';
import '../../services/logger_service.dart';
import '../../models/user_model.dart';
import 'dart:math';

class VerifyScreen extends StatefulWidget {
  const VerifyScreen({super.key});
  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  CameraController? _cameraController;
  final _fn = FacenetService();
  List<UserModel> _users = [];
  bool _isLoading = true;
  bool _isMatching = false;
  UserModel? _matchedUser;
  double? _matchConfidence;
  double? _matchDistance;
  List<_MatchResult> _allMatches = [];

  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    try {
      AppLogger.i('Initializing verification screen');

      // Initialize camera first
      await _initCamera();

      // Then load model
      await _fn.loadModel('assets/models/facenet.tflite');

      // Finally load users
      await _loadUsers();

      setState(() => _isLoading = false);

      AppLogger.i('Verification screen initialized successfully');
    } catch (e, s) {
      AppLogger.e('Error initializing verification screen', e, s);
      setState(() => _isLoading = false);

      // Show error to user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Initialization failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        throw Exception('No cameras available');
      }

      _cameraController = CameraController(
        cameras.first,
        ResolutionPreset.medium,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await _cameraController!.initialize();

      // Start preview
      await _cameraController!.startImageStream((image) {
        // Camera is working, you can update UI here if needed
      });

      AppLogger.i('Camera initialized successfully');
    } catch (e, s) {
      AppLogger.e('Error initializing camera', e, s);
      rethrow;
    }
  }

  Future<void> _loadUsers() async {
    try {
      final users = await StorageService.loadAllUsers();

      // Log user information
      AppLogger.i('📂 Loading users from storage...');
      AppLogger.i('Total users found: ${users.length}');

      for (final user in users) {
        AppLogger.d('👤 User: ${user.name} - Embedding: ${user.faceEmbedding.length}D');
        AppLogger.d('    Norm: ${_computeNorm(user.faceEmbedding).toStringAsFixed(4)}');
      }

      setState(() {
        _users = users;
        _isLoading = false;
      });

      AppLogger.i('✅ Loaded ${users.length} users for verification');

    } catch (e, s) {
      AppLogger.e('❌ Error loading users', e, s);
      setState(() => _isLoading = false);
    }
  }

  _MatchResult? _findBestMatch(List<double> capturedEmb) {
    if (_users.isEmpty) {
      AppLogger.i('❌ No users to compare with');
      return null;
    }

    AppLogger.i('🔍 Starting face matching process...');
    AppLogger.i('📊 Captured embedding: ${capturedEmb.length}D');

    List<_MatchResult> allMatches = [];
    _MatchResult? bestMatch;

    // Normalize captured embedding once
    final normCaptured = _normalizeEmbedding(capturedEmb);

    for (final user in _users) {
      final userEmb = user.faceEmbedding;

      // Skip users with different embedding dimensions
      if (capturedEmb.length != userEmb.length) {
        AppLogger.w('⚠️ Dimension mismatch: ${capturedEmb.length} vs ${userEmb.length} for ${user.name}');
        continue;
      }

      // Normalize user embedding
      final normUser = _normalizeEmbedding(userEmb);

      // Use FacenetService's compareEmbeddings for consistency
      final matchResult = _fn.compareEmbeddings(normCaptured, normUser, userName: user.name);

      final match = _MatchResult(
        user: user,
        distance: matchResult.distance,
        confidence: matchResult.confidence,
        isMatch: matchResult.isMatch,
      );

      allMatches.add(match);
      AppLogger.d('  ${user.name}: distance=${match.distance.toStringAsFixed(4)}, '
          'confidence=${match.confidence.toStringAsFixed(4)}, match=${match.isMatch}');

      // Update best match
      if (match.isMatch && (bestMatch == null || match.distance < bestMatch.distance)) {
        bestMatch = match;
      }
    }

    // Sort matches by distance
    allMatches.sort((a, b) => a.distance.compareTo(b.distance));
    _allMatches = allMatches;

    if (bestMatch != null) {
      AppLogger.i('🎯 Best match found: "${bestMatch.user.name}"');
      AppLogger.i('📏 Distance: ${bestMatch.distance.toStringAsFixed(4)}');
      AppLogger.i('📈 Confidence: ${bestMatch.confidence.toStringAsFixed(4)} '
          '(${(bestMatch.confidence * 100).toStringAsFixed(1)}%)');

      // Additional validation: ensure confidence is reasonable
      if (bestMatch.confidence < 0.4) {
        AppLogger.w('⚠️ Match found but confidence too low: ${bestMatch.confidence}');
        return null;
      }

      return bestMatch;
    } else {
      AppLogger.i('❌ No valid match found');
      if (allMatches.isNotEmpty) {
        AppLogger.d('Closest match: ${allMatches.first.user.name} '
            '(distance: ${allMatches.first.distance.toStringAsFixed(4)})');
      }
      return null;
    }
  }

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

  double _computeNorm(List<double> embedding) {
    double norm = 0.0;
    for (double value in embedding) {
      norm += value * value;
    }
    return sqrt(norm);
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
                'Loading Model and Users...',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Face Verification'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadUsers,
            tooltip: 'Refresh Users',
          ),
        ],
      ),
      body: _buildBody(),
      backgroundColor: Colors.grey.shade50,
    );
  }

  Widget _buildBody() {
    return Column(
      children: [
        // Camera Preview
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: CameraPreviewWidget(
              onReady: (c) => _cameraController = c,
              onError: (e) {
                AppLogger.e('Camera error', e);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Camera error: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              },
            ),
          ),
        ),

        // Match Result
        if (_matchedUser != null) _buildMatchResult(),

        // Statistics
        _buildStatistics(),

        // Verify Button
        Container(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton.icon(
            onPressed: _isMatching || _cameraController == null
                ? null
                : _captureAndMatch,
            icon: _isMatching
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
                : const Icon(Icons.face_retouching_natural, size: 24),
            label: Text(
              _isMatching ? 'Verifying...' : 'Verify Face',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 56),
              backgroundColor: Colors.blue.shade700,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 4,
              shadowColor: Colors.blue.shade200,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMatchResult() {
    final confidenceColor = _matchConfidence != null
        ? (_matchConfidence! > 0.7 ? Colors.green :
    _matchConfidence! > 0.5 ? Colors.orange : Colors.red)
        : Colors.grey;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: confidenceColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: confidenceColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: confidenceColor.withOpacity(0.2),
            ),
            child: Icon(
              _matchConfidence != null && _matchConfidence! > 0.7
                  ? Icons.verified
                  : Icons.warning,
              color: confidenceColor,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _matchConfidence != null && _matchConfidence! > 0.7
                      ? '✅ Verified Successfully'
                      : '⚠️ Low Confidence Match',
                  style: TextStyle(
                    fontSize: 14,

                    color: confidenceColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'User: ${_matchedUser!.name}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (_matchDistance != null)
                  Text(
                    'Distance: ${_matchDistance!.toStringAsFixed(4)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                    ),
                  ),
                if (_matchConfidence != null)
                  Text(
                    'Confidence: ${(_matchConfidence! * 100).toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatistics() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            icon: Icons.group,
            label: 'Users',
            value: _users.length.toString(),
            color: Colors.blue,
          ),
          Container(
            height: 40,
            width: 1,
            color: Colors.grey.shade300,
          ),
          _buildStatItem(
            icon: Icons.face,
            label: 'Threshold',
            value: '${(FacenetService.matchThreshold * 100).toInt()}%',
            color: Colors.purple,
          ),
          Container(
            height: 40,
            width: 1,
            color: Colors.grey.shade300,
          ),
          _buildStatItem(
            icon: Icons.security,
            label: 'Status',
            value: _isLoading ? 'Loading' : 'Ready',
            color: _isLoading ? Colors.orange : Colors.green,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Future<void> _captureAndMatch() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      AppLogger.w('Camera not ready for verification');
      return;
    }

    setState(() {
      _isMatching = true;
      _matchedUser = null;
      _matchConfidence = null;
      _matchDistance = null;
      _allMatches.clear();
    });

    AppLogger.i('Starting face verification process');

    try {
      // Capture image
      final xfile = await _cameraController!.takePicture();
      final bytes = await xfile.readAsBytes();
      AppLogger.i('Face captured, bytes length: ${bytes.length}');

      // Generate embedding
      List<double> emb;
      try {
        emb = _fn.predict(bytes);
      } catch (e) {
        // Fallback to alternative method
        AppLogger.w('Standard prediction failed, trying alternative');
        emb = _fn.predictAlternative(bytes);
      }

      AppLogger.i('Face embedding generated: ${emb.length} dimensions');

      // Find best match
      final matchResult = _findBestMatch(emb);

      setState(() {
        _isMatching = false;
        if (matchResult != null) {
          _matchedUser = matchResult.user;
          _matchConfidence = matchResult.confidence;
          _matchDistance = matchResult.distance;
        }
      });

      if (matchResult != null) {
        AppLogger.i('User matched: ${matchResult.user.name} with confidence ${matchResult.confidence}');

        // Log all matches for debugging
        AppLogger.d('All matches sorted by distance:');
        for (var match in _allMatches.take(5)) {
          AppLogger.d('  ${match.user.name}: ${match.distance.toStringAsFixed(4)} '
              '(${match.confidence.toStringAsFixed(4)})');
        }

        // Show success dialog
        _showMatchResultDialog(matchResult.user, matchResult.confidence, matchResult.distance);
      } else {
        AppLogger.i('No match found');

        // Log closest matches for debugging
        if (_allMatches.isNotEmpty) {
          AppLogger.d('Closest matches:');
          for (var match in _allMatches.take(3)) {
            AppLogger.d('  ${match.user.name}: ${match.distance.toStringAsFixed(4)}');
          }
        }

        // Show no match dialog with more information
        _showNoMatchDialog();
      }
    } catch (e, s) {
      setState(() => _isMatching = false);
      AppLogger.e('Error in face verification', e, s);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Verification failed: ${e.toString()}'),
          backgroundColor: Colors.red.shade700,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _showMatchResultDialog(UserModel user, double confidence, double distance) {
    final confidenceColor = confidence > 0.7
        ? Colors.green
        : confidence > 0.5
        ? Colors.orange
        : Colors.red;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              confidence > 0.7 ? Icons.verified : Icons.warning,
              color: confidenceColor,
              size: 24,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                confidence > 0.7
                    ? 'Verified Successfully!'
                    : 'Low Confidence Match',
                style: TextStyle(
                  color: confidenceColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text('Age: ${user.age}'),
              if (user.phone.isNotEmpty) Text('Phone: ${user.phone}'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    // Distance Row - Fixed with Expanded
                    Row(
                      children: [
                        const Expanded(
                          flex: 2,
                          child: Text(
                            'Distance:',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            distance.toStringAsFixed(4),
                            style: TextStyle(
                              color: distance < 0.3
                                  ? Colors.green
                                  : distance < 0.4
                                  ? Colors.orange
                                  : Colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Confidence Row - Fixed with Expanded
                    Row(
                      children: [
                        const Expanded(
                          flex: 2,
                          child: Text(
                            'Confidence:',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            '${(confidence * 100).toStringAsFixed(1)}%',
                            style: TextStyle(
                              color: confidenceColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Progress bar
                    LinearProgressIndicator(
                      value: confidence,
                      backgroundColor: Colors.grey.shade300,
                      color: confidenceColor,
                      minHeight: 6,
                    ),
                    const SizedBox(height: 8),

                    // Threshold info
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Threshold: ${(FacenetService.matchThreshold * 100).toInt()}%',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
  void _showNoMatchDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              Icons.warning_amber,
              color: Colors.orange.shade700,
              size: 30,
            ),
            const SizedBox(width: 10),
            const Text(
              'No Match Found',
              style: TextStyle(
                color: Colors.orange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'The face doesn\'t match any registered user.',
              textAlign: TextAlign.center,
            ),
            if (_allMatches.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Closest matches:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                    ..._allMatches.take(3).map((match) => Text(
                      '• ${match.user.name}: distance=${match.distance.toStringAsFixed(4)}',
                      style: const TextStyle(fontSize: 13),
                    )),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lightbulb, color: Colors.orange.shade700, size: 20),
                      const SizedBox(width: 8),
                      const Text('Tips for better recognition:'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Ensure good lighting\n• Face the camera directly\n• Remove glasses if possible\n• Make sure face is clearly visible',
                    style: TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Try Again'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/register');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Register New User'),
          ),
        ],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}

class _MatchResult {
  final UserModel user;
  final double distance;
  final double confidence;
  final bool isMatch;

  _MatchResult({
    required this.user,
    required this.distance,
    required this.confidence,
    required this.isMatch,
  });
}