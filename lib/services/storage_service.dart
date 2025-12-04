import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import 'logger_service.dart';

class StorageService {
  static const String _key = "registered_users";

  /// SAVE USER
  static Future<void> saveUser(UserModel user) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Load existing users
      final List<UserModel> users = await loadAllUsers();

      // Remove user with same ID (update)
      users.removeWhere((u) => u.id == user.id);

      // Validate embedding before saving
      if (!_isValidEmbedding(user.faceEmbedding)) {
        throw Exception('Invalid embedding for user ${user.name}');
      }

      // Add updated user
      users.add(user);

      // Encode list
      final encoded = users.map((u) => jsonEncode(u.toJson())).toList();

      // Save
      await prefs.setStringList(_key, encoded);

      AppLogger.i("✅ User saved: ${user.name}");
      AppLogger.d("   Embedding dimension: ${user.faceEmbedding.length}");
      AppLogger.d("   Embedding norm: ${_computeNorm(user.faceEmbedding).toStringAsFixed(4)}");
      AppLogger.d("   Total users: ${users.length}");

    } catch (e, s) {
      AppLogger.e("❌ SAVE ERROR", e, s);
      rethrow;
    }
  }

  /// LOAD ALL USERS
  static Future<List<UserModel>> loadAllUsers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_key);

      if (saved == null || saved.isEmpty) {
        AppLogger.i("📭 NO USERS FOUND IN STORAGE");
        return [];
      }

      final List<UserModel> users = [];

      for (var userJson in saved) {
        try {
          final map = jsonDecode(userJson);
          final user = UserModel.fromJson(map);

          // Validate loaded embedding
          if (_isValidEmbedding(user.faceEmbedding)) {
            users.add(user);
            AppLogger.d("📖 Loaded user: ${user.name} (${user.faceEmbedding.length}D)");
          } else {
            AppLogger.w("⚠️ Skipping invalid embedding for user: ${user.name}");
          }

        } catch (e, s) {
          AppLogger.e("❌ PARSING ERROR for: $userJson", e, s);
        }
      }

      AppLogger.i("✅ Loaded ${users.length} users from storage");

      // Log embedding information
      if (users.isNotEmpty) {
        AppLogger.d("📊 Embedding information:");
        for (final user in users) {
          final norm = _computeNorm(user.faceEmbedding);
          final minValue = user.faceEmbedding.reduce((a, b) => a < b ? a : b);
          final maxValue = user.faceEmbedding.reduce((a, b) => a > b ? a : b);

          AppLogger.d("   ${user.name}: ${user.faceEmbedding.length}D, "
              "norm: ${norm.toStringAsFixed(4)}, "
              "range: [${minValue.toStringAsFixed(3)}, ${maxValue.toStringAsFixed(3)}]");
        }
      }

      return users;

    } catch (e, s) {
      AppLogger.e("❌ LOAD ERROR", e, s);
      return [];
    }
  }

  /// DELETE USER
  static Future<void> deleteUser(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final users = await loadAllUsers();

      users.removeWhere((u) => u.id == id);

      final encoded = users.map((u) => jsonEncode(u.toJson())).toList();

      await prefs.setStringList(_key, encoded);

      AppLogger.i("🗑️ User deleted: $id");
      AppLogger.d("   Remaining users: ${users.length}");
    } catch (e, s) {
      AppLogger.e("❌ DELETE ERROR", e, s);
    }
  }

  /// CLEAR ALL - For testing
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    AppLogger.i("🧹 ALL USERS CLEARED");
  }

  /// DEBUG INFO
  static Future<void> debugStorage() async {
    final users = await loadAllUsers();
    AppLogger.i("=== STORAGE DEBUG ===");
    AppLogger.i("Total users: ${users.length}");

    for (final user in users) {
      AppLogger.i("User: ${user.name}");
      AppLogger.i("  ID: ${user.id}");
      AppLogger.i("  Embedding: ${user.faceEmbedding.length}D");
      AppLogger.i("  Embedding norm: ${_computeNorm(user.faceEmbedding).toStringAsFixed(4)}");
      AppLogger.i("  Age: ${user.age}");
      AppLogger.i("  Phone: ${user.phone}");
    }
  }

  /// Validate embedding quality
  static bool _isValidEmbedding(List<double> embedding) {
    if (embedding.isEmpty) {
      return false;
    }

    final norm = _computeNorm(embedding);

    // Check for reasonable norm (should be close to 1 after normalization)
    if (norm < 0.1 || norm > 10) { // Allow some margin
      AppLogger.w("⚠️ Invalid embedding norm: $norm");
      return false;
    }

    // Check for NaN or infinite values
    for (var value in embedding) {
      if (value.isNaN || value.isInfinite) {
        AppLogger.w("⚠️ Invalid embedding value detected");
        return false;
      }
    }

    return true;
  }

  /// Compute L2 norm
  static double _computeNorm(List<double> vector) {
    double norm = 0.0;
    for (final value in vector) {
      norm += value * value;
    }
    return norm == 0 ? 0 : norm;
  }
}