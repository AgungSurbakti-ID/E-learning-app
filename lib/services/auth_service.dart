// lib/services/auth_service.dart

import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class AuthService {
  static const String _usersKey = 'users';
  static const String _currentUserKey = 'currentUser';

  // Simpan semua user
  Future<List<UserModel>> _getUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final String? usersJson = prefs.getString(_usersKey);
    if (usersJson == null) return [];
    final List<dynamic> usersList = jsonDecode(usersJson);
    return usersList.map((u) => UserModel.fromMap(u)).toList();
  }

  Future<void> _saveUsers(List<UserModel> users) async {
    final prefs = await SharedPreferences.getInstance();
    final String usersJson = jsonEncode(users.map((u) => u.toMap()).toList());
    await prefs.setString(_usersKey, usersJson);
  }

  // Register
  Future<String?> register({
    required String nama,           // <-- diganti dari fullName
    required String username,
    required String password,
    required String role,
    // Parameter tambahan khusus dosen (opsional untuk mahasiswa)
    String? nidn,
    String? emailInstitusi,
    File? suratTugas,
  }) async {
    final users = await _getUsers();

    // Cek username sudah ada
    final exists = users.any(
      (u) => u.username.toLowerCase() == username.toLowerCase(),
    );
    if (exists) return 'Username sudah digunakan. Pilih username lain.';

    if (nama.trim().isEmpty) return 'Nama lengkap tidak boleh kosong.';
    if (username.trim().isEmpty) return 'Username tidak boleh kosong.';
    if (password.length < 6) return 'Password minimal 6 karakter.';

    // Validasi tambahan khusus dosen
    if (role == 'dosen') {
      if (nidn == null || nidn.trim().isEmpty) return 'NIDN tidak boleh kosong.';
      if (nidn.trim().length < 8) return 'NIDN minimal 8 digit.';
      if (emailInstitusi == null || emailInstitusi.trim().isEmpty) {
        return 'Email institusi tidak boleh kosong.';
      }
      if (!emailInstitusi.contains('@') || !emailInstitusi.endsWith('.ac.id')) {
        return 'Gunakan email institusi yang valid (.ac.id).';
      }
      if (suratTugas == null) return 'Surat Tugas / SK Dosen wajib diunggah.';
    }

    // Untuk dosen, status awal adalah 'pending' (menunggu verifikasi admin)
    // Untuk mahasiswa, status langsung 'active'
    final String status = role == 'dosen' ? 'pending' : 'active';

    // Simpan nama file surat tugas (opsional, untuk referensi admin)
    final String? suratTugasNama = suratTugas != null
        ? suratTugas.path.split('/').last
        : null;

    final newUser = UserModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      fullName: nama.trim(),
      username: username.trim(),
      password: password,
      role: role,
      status: status,               // <-- field baru
      nidn: nidn?.trim(),           // <-- field baru
      emailInstitusi: emailInstitusi?.trim(), // <-- field baru
      suratTugasNama: suratTugasNama,        // <-- field baru
    );

    users.add(newUser);
    await _saveUsers(users);
    return null; // null = sukses
  }

  // Login
  Future<UserModel?> login(String username, String password) async {
    final users = await _getUsers();
    try {
      final user = users.firstWhere(
        (u) =>
            u.username.toLowerCase() == username.toLowerCase() &&
            u.password == password,
      );

      // Blokir dosen yang belum diverifikasi
      if (user.role == 'dosen' && user.status == 'pending') {
        throw Exception('PENDING');
      }

      // Simpan current user
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_currentUserKey, jsonEncode(user.toMap()));
      return user;
    } catch (e) {
      return null;
    }
  }

  // Login dengan pesan error spesifik
  Future<String?> loginWithMessage(String username, String password) async {
    final users = await _getUsers();
    final matched = users.where(
      (u) => u.username.toLowerCase() == username.toLowerCase() && u.password == password,
    );

    if (matched.isEmpty) return 'Username atau password salah.';

    final user = matched.first;

    if (user.role == 'dosen' && user.status == 'pending') {
      return 'Akun dosen Anda masih menunggu verifikasi admin.';
    }

    // Simpan current user
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currentUserKey, jsonEncode(user.toMap()));
    return null; // null = sukses
  }

  // Get current logged in user
  Future<UserModel?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final String? userJson = prefs.getString(_currentUserKey);
    if (userJson == null) return null;
    return UserModel.fromMap(jsonDecode(userJson));
  }

  // Logout
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserKey);
  }

  // [ADMIN] Ambil semua dosen yang pending
  Future<List<UserModel>> getPendingDosen() async {
    final users = await _getUsers();
    return users.where((u) => u.role == 'dosen' && u.status == 'pending').toList();
  }

  // [ADMIN] Approve atau reject dosen
  Future<void> updateDosenStatus(String userId, String status) async {
    final users = await _getUsers();
    final index = users.indexWhere((u) => u.id == userId);
    if (index != -1) {
      users[index] = users[index].copyWith(status: status);
      await _saveUsers(users);
    }
  }
}