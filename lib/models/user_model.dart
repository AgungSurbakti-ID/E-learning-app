// lib/models/user_model.dart

class UserModel {
  final String id;
  final String fullName;
  final String username;
  final String password;
  final String role; // 'mahasiswa', 'dosen', 'admin'
  final String status; // 'active', 'pending', 'rejected'
  final String? nidn;
  final String? emailInstitusi;
  final String? suratTugasNama;
  final String? suratTugasUrl; // URL file di Firebase Storage

  UserModel({
    required this.id,
    required this.fullName,
    required this.username,
    required this.password,
    required this.role,
    this.status = 'active',
    this.nidn,
    this.emailInstitusi,
    this.suratTugasNama,
    this.suratTugasUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fullName': fullName,
      'username': username,
      'password': password,
      'role': role,
      'status': status,
      'nidn': nidn,
      'emailInstitusi': emailInstitusi,
      'suratTugasNama': suratTugasNama,
      'suratTugasUrl': suratTugasUrl,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      fullName: map['fullName'] ?? '',
      username: map['username'] ?? '',
      password: map['password'] ?? '',
      role: map['role'] ?? 'mahasiswa',
      status: map['status'] ?? 'active',
      nidn: map['nidn'],
      emailInstitusi: map['emailInstitusi'],
      suratTugasNama: map['suratTugasNama'],
      suratTugasUrl: map['suratTugasUrl'],
    );
  }

  UserModel copyWith({
    String? id,
    String? fullName,
    String? username,
    String? password,
    String? role,
    String? status,
    String? nidn,
    String? emailInstitusi,
    String? suratTugasNama,
    String? suratTugasUrl,
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      password: password ?? this.password,
      role: role ?? this.role,
      status: status ?? this.status,
      nidn: nidn ?? this.nidn,
      emailInstitusi: emailInstitusi ?? this.emailInstitusi,
      suratTugasNama: suratTugasNama ?? this.suratTugasNama,
      suratTugasUrl: suratTugasUrl ?? this.suratTugasUrl,
    );
  }
}