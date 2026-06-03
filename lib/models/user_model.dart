enum UserRole {
  admin,
  dokter;

  String get label => this == UserRole.admin ? 'Admin Toko' : 'Dokter';

  static UserRole fromString(String value) {
    return value == 'admin' ? UserRole.admin : UserRole.dokter;
  }

  String get firestoreValue => name;
}

class UserModel {
  static const String collection = 'users';
  static const String idPrefix = 'usr';

  final String id;
  final String username;
  final String displayName;
  final UserRole role;

  const UserModel({
    required this.id,
    required this.username,
    required this.displayName,
    required this.role,
  });

  bool get isDokter => role == UserRole.dokter;
  bool get isAdmin => role == UserRole.admin;

  factory UserModel.fromMap(Map<String, dynamic> data, String documentId) {
    return UserModel(
      id: documentId,
      username: data['username'] ?? '',
      displayName: data['displayName'] ?? '',
      role: UserRole.fromString(data['role'] ?? 'admin'),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'username': username,
      'displayName': displayName,
      'role': role.firestoreValue,
    };
  }
}
