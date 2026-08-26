class UserModel {
  final String id;
  final String username;
  final String email;
  final String fullName;
  final String selectedLanguage;
  final bool isAdmin;

  UserModel({
    required this.id,
    required this.username,
    required this.email,
    required this.fullName,
    required this.selectedLanguage,
    required this.isAdmin,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'full_name': fullName,
      'selected_language': selectedLanguage,
      'is_admin': isAdmin,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      username: map['username'] ?? '',
      email: map['email'] ?? '',
      fullName: map['full_name'] ?? '',
      selectedLanguage: map['selected_language'] ?? 'English (US)',
      isAdmin: map['is_admin'] ?? false,
    );
  }
}
