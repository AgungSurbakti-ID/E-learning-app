// lib/models/absensi_model.dart

class SesiAbsensiModel {
  final String id;
  final String dosenId;
  final String dosenNama;
  final String mataKuliah;
  final DateTime mulai;
  final DateTime selesai; // mulai + durasi
  final String status; // 'aktif' | 'selesai'

  SesiAbsensiModel({
    required this.id,
    required this.dosenId,
    required this.dosenNama,
    required this.mataKuliah,
    required this.mulai,
    required this.selesai,
    required this.status,
  });

  bool get isAktif =>
      status == 'aktif' && DateTime.now().isBefore(selesai);

  int get sisaDetik =>
      selesai.difference(DateTime.now()).inSeconds.clamp(0, 999999);

  Map<String, dynamic> toMap() => {
        'id': id,
        'dosenId': dosenId,
        'dosenNama': dosenNama,
        'mataKuliah': mataKuliah,
        'mulai': mulai.toIso8601String(),
        'selesai': selesai.toIso8601String(),
        'status': status,
      };

  factory SesiAbsensiModel.fromMap(Map<String, dynamic> map) =>
      SesiAbsensiModel(
        id: map['id'] ?? '',
        dosenId: map['dosenId'] ?? '',
        dosenNama: map['dosenNama'] ?? '',
        mataKuliah: map['mataKuliah'] ?? '',
        mulai: DateTime.parse(map['mulai']),
        selesai: DateTime.parse(map['selesai']),
        status: map['status'] ?? 'aktif',
      );

  SesiAbsensiModel copyWith({String? status}) => SesiAbsensiModel(
        id: id,
        dosenId: dosenId,
        dosenNama: dosenNama,
        mataKuliah: mataKuliah,
        mulai: mulai,
        selesai: selesai,
        status: status ?? this.status,
      );
}

class AbsensiModel {
  final String id;
  final String sesiId;
  final String mahasiswaId;
  final String mahasiswaNama;
  final String mataKuliah;
  final DateTime waktuAbsen;
  final String status; // 'hadir'

  AbsensiModel({
    required this.id,
    required this.sesiId,
    required this.mahasiswaId,
    required this.mahasiswaNama,
    required this.mataKuliah,
    required this.waktuAbsen,
    required this.status,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'sesiId': sesiId,
        'mahasiswaId': mahasiswaId,
        'mahasiswaNama': mahasiswaNama,
        'mataKuliah': mataKuliah,
        'waktuAbsen': waktuAbsen.toIso8601String(),
        'status': status,
      };

  factory AbsensiModel.fromMap(Map<String, dynamic> map) => AbsensiModel(
        id: map['id'] ?? '',
        sesiId: map['sesiId'] ?? '',
        mahasiswaId: map['mahasiswaId'] ?? '',
        mahasiswaNama: map['mahasiswaNama'] ?? '',
        mataKuliah: map['mataKuliah'] ?? '',
        waktuAbsen: DateTime.parse(map['waktuAbsen']),
        status: map['status'] ?? 'hadir',
      );
}