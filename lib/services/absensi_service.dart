// lib/services/absensi_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/absensi_model.dart';
import '../services/notification_service.dart';

class AbsensiService {
  static final _db = FirebaseFirestore.instance;

  // ── Dosen: buat sesi absensi ──────────────────────────────
  static Future<String?> bukaSesi({
    required String dosenId,
    required String dosenNama,
    required String mataKuliah,
    required int durasiMenit,
  }) async {
    try {
      final now = DateTime.now();
      final id = 'sesi_${now.millisecondsSinceEpoch}';
      final sesi = SesiAbsensiModel(
        id: id,
        dosenId: dosenId,
        dosenNama: dosenNama,
        mataKuliah: mataKuliah,
        mulai: now,
        selesai: now.add(Duration(minutes: durasiMenit)),
        status: 'aktif',
      );
      await _db.collection('sesi_absensi').doc(id).set(sesi.toMap());

      // ── Push notification ke dosen ──
      final notifId = now.millisecondsSinceEpoch % 100000;
      await NotificationService.showAbsensiNotif(
        id: notifId,
        title: '✅ Sesi Absensi Dibuka',
        body: '$mataKuliah • $durasiMenit menit',
        payload: 'sesi_$id',
      );

      // ── In-app notification ──
      final notifs = await NotificationService.loadInAppNotifs();
      notifs.insert(0, {
        'title': '✅ Sesi Absensi Dibuka',
        'body': '$mataKuliah aktif selama $durasiMenit menit.',
        'time': now.toIso8601String(),
        'type': 'absensi',
      });
      await NotificationService.saveInAppNotifs(notifs);

      return null; // sukses
    } catch (e) {
      return 'Gagal membuka sesi: $e';
    }
  }

  // ── Dosen: tutup sesi manual ──────────────────────────────
  static Future<void> tutupSesi(String sesiId) async {
    await _db
        .collection('sesi_absensi')
        .doc(sesiId)
        .update({'status': 'selesai'});
  }

  // ── Ambil semua sesi aktif (untuk mahasiswa) ──────────────
  static Future<List<SesiAbsensiModel>> getSesiAktif() async {
    final snapshot = await _db
        .collection('sesi_absensi')
        .where('status', isEqualTo: 'aktif')
        .get();

    final now = DateTime.now();
    final result = <SesiAbsensiModel>[];

    for (final doc in snapshot.docs) {
      final sesi = SesiAbsensiModel.fromMap(doc.data());
      if (now.isBefore(sesi.selesai)) {
        result.add(sesi);

        // ── In-app notif: ada sesi baru (dedup pakai sesiId) ──
        final alreadySeen =
            await NotificationService.isAbsensiNotifSeen(sesi.id);
        if (!alreadySeen) {
          await NotificationService.showAbsensiNotif(
            id: sesi.id.hashCode % 100000,
            title: '📋 Sesi Absensi Tersedia',
            body: '${sesi.mataKuliah} oleh ${sesi.dosenNama}',
            payload: 'sesi_${sesi.id}',
          );

          final notifs = await NotificationService.loadInAppNotifs();
          notifs.insert(0, {
            'title': '📋 Sesi Absensi Tersedia',
            'body': '${sesi.mataKuliah} oleh ${sesi.dosenNama}',
            'time': now.toIso8601String(),
            'type': 'absensi',
          });
          await NotificationService.saveInAppNotifs(notifs);
          await NotificationService.markAbsensiNotifSeen(sesi.id);
        }
      } else {
        // Auto-tutup sesi yang sudah lewat waktunya
        await tutupSesi(sesi.id);
      }
    }
    return result;
  }

  // ── Ambil sesi milik dosen tertentu ───────────────────────
  // FIX: Hapus orderBy untuk menghindari error Firestore index,
  // pengurutan dilakukan di sisi Flutter
  static Future<List<SesiAbsensiModel>> getSesiByDosen(
      String dosenId) async {
    final snapshot = await _db
        .collection('sesi_absensi')
        .where('dosenId', isEqualTo: dosenId)
        .get();

    final list = snapshot.docs
        .map((doc) => SesiAbsensiModel.fromMap(doc.data()))
        .toList();

    // Urutkan dari sesi terbaru ke terlama
    list.sort((a, b) => b.mulai.compareTo(a.mulai));
    return list;
  }

  // ── Mahasiswa: submit absensi ─────────────────────────────
  static Future<String?> submitAbsensi({
    required String sesiId,
    required String mahasiswaId,
    required String mahasiswaNama,
    required String mataKuliah,
  }) async {
    try {
      // Cek apakah sudah absen di sesi ini
      final existing = await _db
          .collection('absensi')
          .where('sesiId', isEqualTo: sesiId)
          .where('mahasiswaId', isEqualTo: mahasiswaId)
          .get();

      if (existing.docs.isNotEmpty) {
        return 'Kamu sudah absen di sesi ini.';
      }

      // Cek sesi masih aktif
      final sesiDoc =
          await _db.collection('sesi_absensi').doc(sesiId).get();
      if (!sesiDoc.exists) return 'Sesi tidak ditemukan.';
      final sesi = SesiAbsensiModel.fromMap(sesiDoc.data()!);
      if (!sesi.isAktif) return 'Sesi absensi sudah berakhir.';

      final now = DateTime.now();
      final id =
          'absensi_${now.millisecondsSinceEpoch}_$mahasiswaId';
      final absensi = AbsensiModel(
        id: id,
        sesiId: sesiId,
        mahasiswaId: mahasiswaId,
        mahasiswaNama: mahasiswaNama,
        mataKuliah: mataKuliah,
        waktuAbsen: now,
        status: 'hadir',
      );

      await _db.collection('absensi').doc(id).set(absensi.toMap());

      // ── Push notification ke mahasiswa ──
      await NotificationService.showAbsensiNotif(
        id: now.millisecondsSinceEpoch % 100000,
        title: '🎉 Absensi Berhasil!',
        body: 'Kamu tercatat hadir di $mataKuliah.',
        payload: 'absensi_$id',
      );

      // ── In-app notification ──
      final notifs = await NotificationService.loadInAppNotifs();
      notifs.insert(0, {
        'title': '🎉 Absensi Berhasil!',
        'body': 'Kamu tercatat hadir di $mataKuliah.',
        'time': now.toIso8601String(),
        'type': 'absensi',
      });
      await NotificationService.saveInAppNotifs(notifs);

      return null; // sukses
    } catch (e) {
      return 'Gagal absen: $e';
    }
  }

  // ── Ambil daftar absensi per sesi (untuk dosen) ───────────
  // FIX: Hapus orderBy untuk menghindari error Firestore index,
  // pengurutan dilakukan di sisi Flutter
  static Future<List<AbsensiModel>> getAbsensiPerSesi(
      String sesiId) async {
    final snapshot = await _db
        .collection('absensi')
        .where('sesiId', isEqualTo: sesiId)
        .get();

    final list = snapshot.docs
        .map((doc) => AbsensiModel.fromMap(doc.data()))
        .toList();

    // Urutkan dari yang pertama absen ke yang terakhir
    list.sort((a, b) => a.waktuAbsen.compareTo(b.waktuAbsen));
    return list;
  }

  // ── Cek apakah mahasiswa sudah absen di sesi ini ──────────
  static Future<bool> sudahAbsen(
      String sesiId, String mahasiswaId) async {
    final snapshot = await _db
        .collection('absensi')
        .where('sesiId', isEqualTo: sesiId)
        .where('mahasiswaId', isEqualTo: mahasiswaId)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  // ── Ambil riwayat absensi mahasiswa ───────────────────────
  // FIX: Hapus orderBy untuk menghindari error Firestore index,
  // pengurutan dilakukan di sisi Flutter
  static Future<List<AbsensiModel>> getRiwayatAbsensi(
      String mahasiswaId) async {
    final snapshot = await _db
        .collection('absensi')
        .where('mahasiswaId', isEqualTo: mahasiswaId)
        .get();

    final list = snapshot.docs
        .map((doc) => AbsensiModel.fromMap(doc.data()))
        .toList();

    // Urutkan dari absensi terbaru ke terlama
    list.sort((a, b) => b.waktuAbsen.compareTo(a.waktuAbsen));
    return list;
  }
}