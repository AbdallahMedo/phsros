import 'package:flutter/material.dart';
import '../../services/biometric_service.dart';
import '../../services/storage_service.dart';
import '../../models/user_model.dart';
import '../../services/logger_service.dart';

class FingerprintScreen extends StatefulWidget {
  const FingerprintScreen({super.key});

  @override
  State<FingerprintScreen> createState() => _FingerprintScreenState();
}

class _FingerprintScreenState extends State<FingerprintScreen> {
  final BiometricService _bio = BiometricService();
  bool _isLoading = false;
  bool _isAuthenticating = false;
  UserModel? _authenticatedUser;
  String _errorMessage = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.purple.shade50,
              Colors.white,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              _buildHeader(),
              Expanded(
                child: _buildContent(),
              ),
              // Auth Button
              _buildAuthButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.shade100,
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
            color: Colors.purple.shade700,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Biometric Login',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.purple.shade800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Use your fingerprint or face ID to login',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.purple.shade100,
            ),
            child: Icon(
              Icons.fingerprint,
              color: Colors.purple.shade700,
              size: 28,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 20),
            Text(
              'Checking biometrics...',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Biometric Illustration
          Container(
            width: 200,
            height: 200,
            margin: const EdgeInsets.symmetric(vertical: 30),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.purple.shade50,
              border: Border.all(
                color: Colors.purple.shade200,
                width: 2,
              ),
            ),
            child: Icon(
              Icons.fingerprint,
              size: 120,
              color: Colors.purple.shade400,
            ),
          ),

          // Instructions
          Text(
            'Place your finger on the sensor',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.purple.shade800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            'Ensure your finger covers the entire sensor area for accurate reading',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 40),

          // Error Message
          if (_errorMessage.isNotEmpty) _buildErrorMessage(),

          // Result Section
          if (_authenticatedUser != null) _buildResultSection(),
        ],
      ),
    );
  }

  Widget _buildErrorMessage() {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error, color: Colors.red.shade700),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _errorMessage,
              style: TextStyle(
                color: Colors.red.shade700,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultSection() {
    final user = _authenticatedUser!;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.green.shade100,
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.green.shade100,
                ),
                child: Icon(
                  Icons.verified,
                  color: Colors.green.shade700,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '✅ Authentication Successful',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade800,
                      ),
                    ),
                    Text(
                      'Welcome back, ${user.name}!',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Divider(color: Colors.green.shade200),
          const SizedBox(height: 16),
          _buildUserDetailItem(
            icon: Icons.person,
            label: 'Name',
            value: user.name,
          ),
          const SizedBox(height: 12),
          _buildUserDetailItem(
            icon: Icons.numbers,
            label: 'Age',
            value: user.age.toString(),
          ),
          if (user.phone.isNotEmpty)
            const SizedBox(height: 12),
          if (user.phone.isNotEmpty)
            _buildUserDetailItem(
              icon: Icons.phone,
              label: 'Phone',
              value: user.phone,
            ),
          const SizedBox(height: 12),
          _buildUserDetailItem(
            icon: Icons.fingerprint,
            label: 'Biometric Status',
            value: user.hasBiometricRegistered ? 'Registered' : 'Not Registered',
            valueColor: user.hasBiometricRegistered ? Colors.green : Colors.orange,
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.home),
            label: const Text('Go to Home'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade600,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserDetailItem({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey.shade600),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: valueColor ?? Colors.grey.shade800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAuthButton() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _isAuthenticating ? null : _authenticateAndGetUser,
          icon: _isAuthenticating
              ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
              : const Icon(Icons.fingerprint),
          label: Text(
            _isAuthenticating ? 'Authenticating...' : 'Authenticate Now',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.purple.shade700,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 5,
          ),
        ),
      ),
    );
  }

  Future<void> _authenticateAndGetUser() async {
    setState(() {
      _isAuthenticating = true;
      _errorMessage = '';
      _authenticatedUser = null;
    });

    try {
      AppLogger.i('Starting biometric authentication');

      final canCheck = await _bio.canCheckBiometrics();
      if (!canCheck) {
        setState(() {
          _errorMessage = 'Biometric authentication is not available on this device.';
        });
        return;
      }

      final available = await _bio.getAvailableBiometrics();
      if (available.isEmpty) {
        setState(() {
          _errorMessage = 'No biometric sensors found. Please set up fingerprint or face ID.';
        });
        return;
      }

      final ok = await _bio.authenticate(
        reason: 'Authenticate to access your profile',
      );

      if (!ok) {
        setState(() {
          _errorMessage = 'Authentication failed or was cancelled.';
        });
        return;
      }

      final allUsers = await StorageService.loadAllUsers();
      AppLogger.i('Loaded ${allUsers.length} users from storage');

      if (allUsers.isEmpty) {
        setState(() {
          _errorMessage = 'No users registered in the system.';
        });
        return;
      }

      final usersWithBiometricIds = await _bio.getUsersWithBiometric();
      AppLogger.i('Users with biometric: $usersWithBiometricIds');

      final usersWithBiometric = allUsers.where((user) {
        return usersWithBiometricIds.contains(user.id) || user.hasBiometricRegistered;
      }).toList();

      AppLogger.i('Found ${usersWithBiometric.length} users with biometric registration');

      if (usersWithBiometric.isEmpty) {
        setState(() {
          _errorMessage = 'No users have registered biometric. Please register first.';
        });
        return;
      }

      if (usersWithBiometric.length == 1) {
        final user = usersWithBiometric.first;
        setState(() {
          _authenticatedUser = user;
        });

        _showSuccessMessage(user);
      } else {
        await _showUserSelectionDialog(usersWithBiometric);
      }

    } catch (e, s) {
      AppLogger.e('Error in biometric authentication', e, s);
      setState(() {
        _errorMessage = 'Authentication error: ${e.toString()}';
      });
    } finally {
      setState(() => _isAuthenticating = false);
    }
  }

// أضف هذه الدالة لعرض رسالة النجاح
  void _showSuccessMessage(UserModel user) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.verified, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    '✅ Authentication Successful',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text('Welcome back, ${user.name}!'),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green.shade700,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _showUserSelectionDialog(List<UserModel> users) async {
    final selectedUser = await showDialog<UserModel>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select User'),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.purple.shade100,
                  child: Text(
                    user.name[0].toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.purple,
                    ),
                  ),
                ),
                title: Text(user.name),
                subtitle: Text('Age: ${user.age}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.pop(context, user),
              );
            },
          ),
        ),
      ),
    );

    if (selectedUser != null) {
      setState(() {
        _authenticatedUser = selectedUser;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Welcome ${selectedUser.name}!'),
          backgroundColor: Colors.green.shade700,
        ),
      );
    }
  }
}