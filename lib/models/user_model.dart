enum UserRole {
  admin,
  dokter,
  manajemen;

  String get label => switch (this) {
        UserRole.admin => 'Admin Toko',
        UserRole.dokter => 'Dokter',
        UserRole.manajemen => 'Manajemen',
      };

  static UserRole fromString(String value) {
    return UserRole.values.firstWhere(
      (role) => role.name == value,
      orElse: () => UserRole.admin,
    );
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
  bool get isManajemen => role == UserRole.manajemen;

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
