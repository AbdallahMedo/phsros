import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'logger_service.dart';

class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();
  SharedPreferences? _prefs;
  bool _isInitialized = false;

  BiometricService();

  Future<void> _initPrefs() async {
    if (!_isInitialized) {
      _prefs = await SharedPreferences.getInstance();
      _isInitialized = true;
      AppLogger.i('BiometricService initialized with SharedPreferences');
    }
  }

  Future<void> _ensureInitialized() async {
    if (!_isInitialized) {
      await _initPrefs();
    }
  }

  Future<void> registerBiometricForUser(String userId) async {
    try {
      await _ensureInitialized();

      final usersWithBiometric = _prefs!.getStringList('users_with_biometric') ?? [];

      if (!usersWithBiometric.contains(userId)) {
        usersWithBiometric.add(userId);
        await _prefs!.setStringList('users_with_biometric', usersWithBiometric);
        AppLogger.i('Biometric registered for user: $userId');
      }
    } catch (e, s) {
      AppLogger.e('Error registering biometric for user', e, s);
    }
  }

  Future<bool> hasUserRegisteredBiometric(String userId) async {
    try {
      await _ensureInitialized();
      final usersWithBiometric = _prefs!.getStringList('users_with_biometric') ?? [];
      return usersWithBiometric.contains(userId);
    } catch (e, s) {
      AppLogger.e('Error checking biometric registration', e, s);
      return false;
    }
  }

  Future<List<String>> getUsersWithBiometric() async {
    try {
      await _ensureInitialized();
      return _prefs!.getStringList('users_with_biometric') ?? [];
    } catch (e, s) {
      AppLogger.e('Error getting users with biometric', e, s);
      return [];
    }
  }

  Future<void> removeBiometricForUser(String userId) async {
    try {
      await _ensureInitialized();
      final usersWithBiometric = _prefs!.getStringList('users_with_biometric') ?? [];
      usersWithBiometric.remove(userId);
      await _prefs!.setStringList('users_with_biometric', usersWithBiometric);
      AppLogger.i('Biometric removed for user: $userId');
    } catch (e, s) {
      AppLogger.e('Error removing biometric for user', e, s);
    }
  }

  Future<void> clearAllBiometrics() async {
    try {
      await _ensureInitialized();
      await _prefs!.remove('users_with_biometric');
      AppLogger.i('All biometrics cleared');
    } catch (e, s) {
      AppLogger.e('Error clearing all biometrics', e, s);
    }
  }


  Future<bool> canCheckBiometrics() async {
    try {
      return await _auth.canCheckBiometrics;
    } catch (e, s) {
      AppLogger.e('Error checking biometrics', e, s);
      return false;
    }
  }

  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } catch (e, s) {
      AppLogger.e('Error getting available biometrics', e, s);
      return [];
    }
  }

  Future<bool> authenticate({required String reason}) async {
    try {
      final didAuthenticate = await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          useErrorDialogs: true,
          stickyAuth: true,
        ),
      );
      AppLogger.i('Biometric authentication result: $didAuthenticate');
      return didAuthenticate;
    } catch (e, s) {
      AppLogger.e('Biometric authentication error', e, s);
      return false;
    }
  }

  Future<Map<String, dynamic>> getBiometricStatus() async {
    try {
      await _ensureInitialized();

      final canCheck = await canCheckBiometrics();
      final available = await getAvailableBiometrics();
      final usersWithBiometric = await getUsersWithBiometric();

      return {
        'canCheck': canCheck,
        'available': available,
        'availableCount': available.length,
        'usersWithBiometric': usersWithBiometric,
        'usersWithBiometricCount': usersWithBiometric.length,
        'isInitialized': _isInitialized,
      };
    } catch (e, s) {
      AppLogger.e('Error getting biometric status', e, s);
      return {
        'canCheck': false,
        'available': [],
        'availableCount': 0,
        'usersWithBiometric': [],
        'usersWithBiometricCount': 0,
        'isInitialized': false,
        'error': e.toString(),
      };
    }
  }
}