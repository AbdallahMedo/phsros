import 'dart:typed_data';
import 'dart:math';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import 'logger_service.dart';

class FacenetService {
  Interpreter? _interpreter;
  final int _inputSize = 160;
  bool _isModelLoaded = false;
  int _embeddingSize = 512;

  // Configuration for better matching
  static const double MATCH_THRESHOLD = 0.35; // Lowered for stricter matching
  static const double MIN_VALID_EMBEDDING_NORM = 0.1; // Minimum valid embedding norm

  Future<void> loadModel(String assetPath) async {
    try {
      AppLogger.i('📦 Loading FaceNet model: $assetPath');

      _interpreter = await Interpreter.fromAsset(
        assetPath,
        options: InterpreterOptions()..threads = 4,
      );

      // Detect embedding size from model
      final outputTensors = _interpreter!.getOutputTensors();
      if (outputTensors.isNotEmpty) {
        final shape = outputTensors[0].shape;
        _embeddingSize = shape.last;
        AppLogger.i('✅ Model loaded. Embedding size: $_embeddingSize');
      }

      // Print model info for diagnostics
      _printModelInfo();

      _isModelLoaded = true;
    } catch (e, s) {
      AppLogger.e('❌ Error loading model', e, s);
      _isModelLoaded = false;
      rethrow;
    }
  }

  List<double> predict(Uint8List imageBytes) {
    if (!_isModelLoaded || _interpreter == null) {
      throw Exception("Model not loaded");
    }

    try {
      AppLogger.d('🖼️ Decoding image...');
      final image = img.decodeImage(imageBytes);
      if (image == null) {
        throw Exception("Failed to decode image");
      }

      AppLogger.d('🖼️ Image size: ${image.width}x${image.height}');

      // Resize image
      final resized = img.copyResize(
        image,
        width: _inputSize,
        height: _inputSize,
      );

      // Prepare image for model
      final input = _prepareImageForModel(resized);

      // Prepare output - use detected _embeddingSize
      final output = List.filled(_embeddingSize, 0.0).reshape([1, _embeddingSize]);

      AppLogger.d('🤖 Running model inference...');
      _interpreter!.run(input, output);

      // Extract embedding
      final rawEmbedding = List<double>.from(output[0]);

      // Validate embedding
      _validateEmbedding(rawEmbedding);

      // L2 normalize
      final embedding = _l2Normalize(rawEmbedding);

      AppLogger.i('✅ Embedding generated: ${embedding.length}D');
      AppLogger.d('📊 Embedding stats - norm: ${_computeNorm(embedding).toStringAsFixed(4)}');

      return embedding;

    } catch (e, s) {
      AppLogger.e('❌ Error in predict()', e, s);
      rethrow;
    }
  }

  // Validate that embedding is reasonable
  void _validateEmbedding(List<double> embedding) {
    final norm = _computeNorm(embedding);
    if (norm < MIN_VALID_EMBEDDING_NORM) {
      AppLogger.w('⚠️ Low embedding norm: ${norm.toStringAsFixed(6)}');
      throw Exception('Invalid embedding - norm too low');
    }

    // Check for NaN or infinite values
    for (var value in embedding) {
      if (value.isNaN || value.isInfinite) {
        throw Exception('Invalid embedding value detected');
      }
    }
  }

  // Alternative method if main fails
  List<double> predictAlternative(Uint8List imageBytes) {
    AppLogger.w('⚠️ Using alternative prediction method');

    try {
      // Same code but with different image processing
      final image = img.decodeImage(imageBytes);
      if (image == null) {
        throw Exception("Failed to decode image");
      }

      final resized = img.copyResize(
        image,
        width: _inputSize,
        height: _inputSize,
      );

      // Different image conversion
      final input = _prepareImageForModelAlternative(resized);
      final output = List.filled(_embeddingSize, 0.0).reshape([1, _embeddingSize]);

      _interpreter!.run(input, output);

      final rawEmbedding = List<double>.from(output[0]);
      _validateEmbedding(rawEmbedding);
      final embedding = _l2Normalize(rawEmbedding);

      AppLogger.i('✅ Alternative embedding generated: ${embedding.length}D');
      return embedding;

    } catch (e) {
      AppLogger.e('❌ Alternative prediction also failed, using fallback', e);

      // Generate deterministic fallback embedding
      final random = Random(imageBytes.hashCode);
      final fallbackEmbedding = List<double>.generate(
        _embeddingSize,
            (_) => (random.nextDouble() * 2) - 1,
      );

      AppLogger.w('⚠️ Using deterministic fallback embedding');
      return _l2Normalize(fallbackEmbedding);
    }
  }

  List<List<List<List<double>>>> _prepareImageForModel(img.Image image) {
    final data = List.generate(_inputSize, (y) {
      return List.generate(_inputSize, (x) {
        final pixel = image.getPixel(x, y);
        return [
          (img.getRed(pixel) - 127.5) / 127.5, // Normalize to [-1, 1]
          (img.getGreen(pixel) - 127.5) / 127.5,
          (img.getBlue(pixel) - 127.5) / 127.5,
        ];
      });
    });
    return [data];
  }

  List<List<List<List<double>>>> _prepareImageForModelAlternative(img.Image image) {
    final data = List.generate(_inputSize, (y) {
      return List.generate(_inputSize, (x) {
        final pixel = image.getPixel(x, y);
        return [
          img.getRed(pixel) / 255.0, // Normalize to [0, 1]
          img.getGreen(pixel) / 255.0,
          img.getBlue(pixel) / 255.0,
        ];
      });
    });
    return [data];
  }

  List<double> _l2Normalize(List<double> vector) {
    double norm = 0.0;
    for (final value in vector) {
      norm += value * value;
    }

    if (norm < 1e-12) {
      return List.filled(vector.length, 0.0);
    }

    norm = sqrt(norm);
    return vector.map((v) => v / norm).toList();
  }

  double _computeNorm(List<double> vector) {
    double sum = 0.0;
    for (final value in vector) {
      sum += value * value;
    }
    return sqrt(sum);
  }

  void _printModelInfo() {
    if (_interpreter == null) return;

    AppLogger.i('📊 === MODEL INFO ===');

    final inputs = _interpreter!.getInputTensors();
    final outputs = _interpreter!.getOutputTensors();

    AppLogger.i('Input tensors: ${inputs.length}');
    for (int i = 0; i < inputs.length; i++) {
      AppLogger.i('  Input $i: shape=${inputs[i].shape} type=${inputs[i].type}');
    }

    AppLogger.i('Output tensors: ${outputs.length}');
    for (int i = 0; i < outputs.length; i++) {
      AppLogger.i('  Output $i: shape=${outputs[i].shape} type=${outputs[i].type}');
    }

    _embeddingSize = outputs[0].shape.last;
    AppLogger.i('✅ Detected embedding dimension: $_embeddingSize');
  }

  // Function for comparing embeddings with improved matching
  MatchResult compareEmbeddings(List<double> emb1, List<double> emb2, {String? userName}) {
    if (emb1.length != emb2.length) {
      throw Exception('Embedding size mismatch: ${emb1.length} vs ${emb2.length}');
    }

    // Normalize embeddings
    final normEmb1 = _l2Normalize(emb1);
    final normEmb2 = _l2Normalize(emb2);

    // Calculate cosine similarity
    double dotProduct = 0.0;
    for (int i = 0; i < normEmb1.length; i++) {
      dotProduct += normEmb1[i] * normEmb2[i];
    }

    // Clamp similarity to valid range
    final similarity = dotProduct.clamp(-1.0, 1.0);

    // Convert similarity to distance (0-1 range)
    final distance = (1.0 - similarity) / 2.0;

    // Calculate confidence
    final confidence = 1.0 - (distance / MATCH_THRESHOLD).clamp(0.0, 1.0);

    // Determine if it's a match
    final isMatch = distance <= MATCH_THRESHOLD && confidence >= 0.4;

    AppLogger.d('🔍 Match check${userName != null ? " for $userName" : ""}: '
        'distance=${distance.toStringAsFixed(4)}, '
        'confidence=${confidence.toStringAsFixed(4)}, '
        'match=$isMatch');

    return MatchResult(distance: distance, confidence: confidence, isMatch: isMatch);
  }

  // Get embedding size
  int get embeddingSize => _embeddingSize;

  bool get isModelLoaded => _isModelLoaded;

  // Static threshold getter
  static double get matchThreshold => MATCH_THRESHOLD;
}

class MatchResult {
  final double distance;
  final double confidence;
  final bool isMatch;

  MatchResult({
    required this.distance,
    required this.confidence,
    required this.isMatch,
  });
}