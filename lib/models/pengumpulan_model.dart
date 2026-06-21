class PengumpulanModel {
  String id;
  String tugasId;
  String mahasiswaId;
  String filePath;
  DateTime tanggalKumpul;
  double? nilai;

  PengumpulanModel({
    required this.id,
    required this.tugasId,
    required this.mahasiswaId,
    required this.filePath,
    required this.tanggalKumpul,
    this.nilai,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tugasId': tugasId,
      'mahasiswaId': mahasiswaId,
      'filePath': filePath,
      'tanggalKumpul': tanggalKumpul.toIso8601String(),
      'nilai': nilai,
    };
  }

  factory PengumpulanModel.fromJson(Map<String, dynamic> json) {
    return PengumpulanModel(
      id: json['id'],
      tugasId: json['tugasId'],
      mahasiswaId: json['mahasiswaId'],
      filePath: json['filePath'],
      tanggalKumpul: DateTime.parse(json['tanggalKumpul']),
      nilai: json['nilai'] != null ? (json['nilai'] as num).toDouble() : null,
    );
  }
}
