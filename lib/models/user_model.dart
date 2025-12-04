import 'dart:convert';

class UserModel {
  final String id;
  final String name;
  final int age;
  final String phone;
  List<double> faceEmbedding;
  final bool hasBiometricRegistered;

  UserModel({
    required this.id,
    required this.name,
    required this.age,
    required this.phone,
    required this.faceEmbedding,
    required this.hasBiometricRegistered,
  });

  /// Convert to Map (for JSON encoding)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'age': age,
      'phone': phone,
      'faceEmbedding': faceEmbedding,
      'hasBiometricRegistered': hasBiometricRegistered,
    };
  }
  factory UserModel.fromMap(Map<String, dynamic> j) {
    try {
      final embedding = j['faceEmbedding'];

      List<double> faceEmbeddingList;

      if (embedding is List) {
        faceEmbeddingList = List<double>.from(
          embedding.map((e) {
            if (e is int) return e.toDouble();
            if (e is double) return e;
            return 0.0;
          }),
        );
      } else {
        faceEmbeddingList = [];
      }

      return UserModel(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
        age: (j['age'] is int) ? j['age'] : (j['age'] is num ? (j['age'] as num).toInt() : 0),
        phone: j['phone']?.toString() ?? '',
        faceEmbedding: faceEmbeddingList,
        hasBiometricRegistered: j['hasBiometricRegistered'] ?? false,
      );
    } catch (e) {
      print('❌ Error parsing UserModel: $e');
      rethrow;
    }
  }

  String toJson() => jsonEncode(toMap());

  factory UserModel.fromJson(String source) =>
      UserModel.fromMap(jsonDecode(source));
}