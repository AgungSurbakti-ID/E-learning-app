// lib/services/store.dart

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';
import '../models/materi_model.dart';

class Store {
  static final _db = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;
  // ← HAPUS: _storage tidak diperlukan lagi

  // ─── Akun Admin Hardcode ─────────────────────────────
  static const String _adminUsername = 'admin';
  static const String _adminPassword = 'admin123';
  static const String _adminId = 'ADMIN_HARDCODE_ID';

  // =====================================================
  // AUTH
  // =====================================================

  static Future<String?> register(
    String nama,
    String username,
    String password,
    String role, {
    String? nidn,
    String? emailInstitusi,
    String? suratTugasUrl, // ← GANTI: dari File? menjadi String? URL
  }) async {
    if (nama.trim().isEmpty) return 'Nama tidak boleh kosong';
    if (username.trim().isEmpty) return 'Username tidak boleh kosong';
    if (username.contains(' ')) return 'Username tidak boleh ada spasi';
    if (password.length < 6) return 'Password minimal 6 karakter';

    // Blokir username 'admin'
    if (username.trim().toLowerCase() == 'admin') {
      return 'Username tidak tersedia';
    }

    if (role == 'dosen') {
      if (nidn == null || nidn.trim().isEmpty) return 'NIDN tidak boleh kosong';
      if (nidn.trim().length < 8) return 'NIDN minimal 8 digit';
      if (emailInstitusi == null || emailInstitusi.trim().isEmpty) {
        return 'Email institusi tidak boleh kosong';
      }
      if (!emailInstitusi.contains('@') || !emailInstitusi.endsWith('.ac.id')) {
        return 'Gunakan email institusi yang valid (.ac.id)';
      }
      // ← GANTI: validasi URL bukan File
      if (suratTugasUrl == null || suratTugasUrl.trim().isEmpty) {
        return 'Link Surat Tugas / SK Dosen wajib diisi';
      }
      if (!suratTugasUrl.startsWith('http://') &&
          !suratTugasUrl.startsWith('https://')) {
        return 'Link tidak valid, harus diawali https://';
      }
    }

    try {
      // Cek username sudah ada
      final existing = await _db
          .collection('users')
          .where('username', isEqualTo: username.trim().toLowerCase())
          .get();
      if (existing.docs.isNotEmpty) return 'Username sudah dipakai';

      final dummyEmail = '${username.trim().toLowerCase()}@elearning.app';
      final credential = await _auth.createUserWithEmailAndPassword(
        email: dummyEmail,
        password: password,
      );
      final uid = credential.user!.uid;

      // ← HAPUS: blok upload Firebase Storage
      // Langsung pakai URL yang sudah diberikan user

      final newUser = UserModel(
        id: uid,
        fullName: nama.trim(),
        username: username.trim().toLowerCase(),
        password: password,
        role: role,
        status: role == 'dosen' ? 'pending' : 'active',
        nidn: nidn?.trim(),
        emailInstitusi: emailInstitusi?.trim(),
        suratTugasNama: null,          // ← tidak ada nama file lokal
        suratTugasUrl: suratTugasUrl,  // ← simpan URL Google Drive langsung
      );

      await _db.collection('users').doc(uid).set(newUser.toMap());
      await _auth.signOut();
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') return 'Username sudah dipakai';
      return 'Pendaftaran gagal: ${e.message}';
    } catch (e) {
      return 'Terjadi kesalahan: ${e.toString()}';
    }
  }

  static Future<UserModel?> login(
    String username,
    String password,
  ) async {
    // Cek login admin hardcode
    if (username.trim().toLowerCase() == _adminUsername &&
        password == _adminPassword) {
      final adminUser = UserModel(
        id: _adminId,
        fullName: 'Administrator',
        username: _adminUsername,
        password: _adminPassword,
        role: 'admin',
        status: 'active',
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('currentUser', jsonEncode(adminUser.toMap()));
      return adminUser;
    }

    try {
      final dummyEmail = '${username.trim().toLowerCase()}@elearning.app';
      final credential = await _auth.signInWithEmailAndPassword(
        email: dummyEmail,
        password: password,
      );
      final uid = credential.user!.uid;
      final doc = await _db.collection('users').doc(uid).get();

      if (!doc.exists) {
        await _auth.signOut();
        return null;
      }

      final user = UserModel.fromMap(doc.data()!);

      if (user.role == 'dosen' && user.status == 'pending') {
        await _auth.signOut();
        return null;
      }
      if (user.status == 'rejected') {
        await _auth.signOut();
        return null;
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('currentUser', jsonEncode(user.toMap()));
      return user;
    } catch (e) {
      return null;
    }
  }

  // Login dengan pesan error spesifik
  static Future<String?> loginWithMessage(
    String username,
    String password,
  ) async {
    // Cek admin hardcode
    if (username.trim().toLowerCase() == _adminUsername &&
        password == _adminPassword) {
      final adminUser = UserModel(
        id: _adminId,
        fullName: 'Administrator',
        username: _adminUsername,
        password: _adminPassword,
        role: 'admin',
        status: 'active',
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('currentUser', jsonEncode(adminUser.toMap()));
      return null; // sukses
    }

    try {
      final dummyEmail = '${username.trim().toLowerCase()}@elearning.app';
      final credential = await _auth.signInWithEmailAndPassword(
        email: dummyEmail,
        password: password,
      );
      final uid = credential.user!.uid;
      final doc = await _db.collection('users').doc(uid).get();

      if (!doc.exists) {
        await _auth.signOut();
        return 'Akun tidak ditemukan';
      }

      final user = UserModel.fromMap(doc.data()!);

      if (user.role == 'dosen' && user.status == 'pending') {
        await _auth.signOut();
        return 'Akun dosen Anda masih menunggu verifikasi admin';
      }
      if (user.status == 'rejected') {
        await _auth.signOut();
        return 'Akun Anda telah ditolak. Hubungi admin.';
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('currentUser', jsonEncode(user.toMap()));
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'wrong-password') {
        return 'Username atau password salah';
      }
      return 'Login gagal: ${e.message}';
    } catch (e) {
      return 'Terjadi kesalahan: ${e.toString()}';
    }
  }

  static Future<UserModel?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('currentUser');
    if (raw == null) return null;
    return UserModel.fromMap(jsonDecode(raw));
  }

  static Future<void> logout() async {
    try { await _auth.signOut(); } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('currentUser');
  }

  // ── [ADMIN] Ambil semua dosen pending ──
  static Future<List<UserModel>> getPendingDosen() async {
    final snapshot = await _db
        .collection('users')
        .where('role', isEqualTo: 'dosen')
        .where('status', isEqualTo: 'pending')
        .get();
    return snapshot.docs
        .map((doc) => UserModel.fromMap(doc.data()))
        .toList();
  }

  // ── [ADMIN] Approve atau reject dosen ──
  static Future<void> updateDosenStatus(String userId, String status) async {
    await _db.collection('users').doc(userId).update({'status': status});
  }

  // =====================================================
  // MATERI
  // =====================================================

  static Future<List<MateriModel>> getMateri() async {
    final snapshot = await _db
        .collection('materi')
        .orderBy('tanggalUpload', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => MateriModel.fromMap(doc.data()))
        .toList();
  }

  static Future<void> addMateri(MateriModel materi) async {
    await _db.collection('materi').doc(materi.id).set(materi.toMap());
  }

  static Future<void> deleteMateri(String id) async {
    await _db.collection('materi').doc(id).delete();
  }

  // =====================================================
  // TUGAS
  // =====================================================

  static Future<List<TugasModel>> getTugas() async {
    final snapshot = await _db
        .collection('tugas')
        .orderBy('tanggalUpload', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => TugasModel.fromMap(doc.data()))
        .toList();
  }

  static Future<void> addTugas(TugasModel tugas) async {
    await _db.collection('tugas').doc(tugas.id).set(tugas.toMap());
  }

  static Future<void> deleteTugas(String id) async {
    await _db.collection('tugas').doc(id).delete();
  }

  // =====================================================
  // PENGUMPULAN TUGAS
  // =====================================================

  static Future<List<PengumpulanTugasModel>> getPengumpulan() async {
    final snapshot = await _db.collection('pengumpulan').get();
    return snapshot.docs
        .map((doc) => PengumpulanTugasModel.fromMap(doc.data()))
        .toList();
  }

  static Future<void> submitTugas(PengumpulanTugasModel pg) async {
    await _db.collection('pengumpulan').doc(pg.id).set(pg.toMap());
  }

  static Future<PengumpulanTugasModel?> getPengumpulanSaya(
    String tugasId,
    String mahasiswaId,
  ) async {
    final snapshot = await _db
        .collection('pengumpulan')
        .where('tugasId', isEqualTo: tugasId)
        .where('mahasiswaId', isEqualTo: mahasiswaId)
        .get();
    if (snapshot.docs.isEmpty) return null;
    return PengumpulanTugasModel.fromMap(snapshot.docs.first.data());
  }

  static Future<List<PengumpulanTugasModel>> getPengumpulanByTugas(
    String tugasId,
  ) async {
    final snapshot = await _db
        .collection('pengumpulan')
        .where('tugasId', isEqualTo: tugasId)
        .get();
    return snapshot.docs
        .map((doc) => PengumpulanTugasModel.fromMap(doc.data()))
        .toList();
  }

  static Future<void> beriNilai(
    String pgId,
    String nilai,
    String feedback,
  ) async {
    await _db.collection('pengumpulan').doc(pgId).update({
      'nilai': nilai,
      'feedback': feedback,
    });
  }
}