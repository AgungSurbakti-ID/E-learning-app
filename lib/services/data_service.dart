// lib/services/data_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/materi_model.dart' hide TugasModel;
import '../models/tugas_model.dart';
import '../models/pengumpulan_model.dart';

class DataService {
  static final _db = FirebaseFirestore.instance;

  // ==================== MATERI ====================

  Future<List<MateriModel>> getMateriList() async {
    final snapshot = await _db
        .collection('materi')
        .orderBy('tanggalUpload', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => MateriModel.fromMap(doc.data()))
        .toList();
  }

  Future<void> addMateri(MateriModel materi) async {
    await _db.collection('materi').doc(materi.id).set(materi.toMap());
  }

  Future<void> updateMateri(MateriModel updated) async {
    await _db.collection('materi').doc(updated.id).update(updated.toMap());
  }

  Future<void> deleteMateri(String id) async {
    await _db.collection('materi').doc(id).delete();
  }

  // ==================== TUGAS ====================

  Future<List<TugasModel>> getTugasList() async {
    final snapshot = await _db
        .collection('tugas')
        .orderBy('deadline', descending: false)
        .get();
    return snapshot.docs
        .map((doc) => TugasModel.fromJson(doc.data()))
        .toList();
  }

  Future<void> addTugas(TugasModel tugas) async {
    await _db.collection('tugas').doc(tugas.id).set(tugas.toJson());
  }

  Future<void> updateTugas(TugasModel tugasBaru) async {
    await _db.collection('tugas').doc(tugasBaru.id).update(tugasBaru.toJson());
  }

  Future<void> deleteTugas(String id) async {
    await _db.collection('tugas').doc(id).delete();
  }

  // ==================== PENGUMPULAN ====================

  Future<List<PengumpulanModel>> getPengumpulanList() async {
    final snapshot = await _db.collection('pengumpulan').get();
    return snapshot.docs
        .map((doc) => PengumpulanModel.fromJson(doc.data()))
        .toList();
  }

  Future<List<PengumpulanModel>> getPengumpulanByTugas(String tugasId) async {
    final snapshot = await _db
        .collection('pengumpulan')
        .where('tugasId', isEqualTo: tugasId)
        .get();
    return snapshot.docs
        .map((doc) => PengumpulanModel.fromJson(doc.data()))
        .toList();
  }

  Future<PengumpulanModel?> getPengumpulanByTugasDanMahasiswa(
    String tugasId,
    String mahasiswaId,
  ) async {
    final snapshot = await _db
        .collection('pengumpulan')
        .where('tugasId', isEqualTo: tugasId)
        .where('mahasiswaId', isEqualTo: mahasiswaId)
        .get();
    if (snapshot.docs.isEmpty) return null;
    return PengumpulanModel.fromJson(snapshot.docs.first.data());
  }

  Future<void> submitTugas(PengumpulanModel data) async {
    await _db.collection('pengumpulan').doc(data.id).set(data.toJson());
  }

  Future<void> beriNilai(String id, double nilai) async {
    await _db.collection('pengumpulan').doc(id).update({'nilai': nilai});
  }
}