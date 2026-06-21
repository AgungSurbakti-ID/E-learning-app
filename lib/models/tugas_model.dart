// lib/models/tugas_model.dart

class TugasModel {
  final String id;
  final String judul;
  final String deskripsi;
  final String deadline;
  final bool isSelesai;

  // Tetap nullable agar fleksibel jika tugas tidak memiliki mata kuliah/dosen spesifik
  final String? mataKuliah;
  final String? dosenNama;
  final String? fileName;
  final String? fileType;
  final int? fileSize;
  final String? filePath;
  final List<String>? allowedFileTypes;
  final int? maxFileSize;

  TugasModel({
    required this.id,
    required this.judul,
    required this.deskripsi,
    required this.deadline,
    this.isSelesai = false,
    this.mataKuliah,
    this.dosenNama,
    this.fileName,
    this.fileType,
    this.fileSize,
    this.filePath,
    this.allowedFileTypes,
    this.maxFileSize,
  });

  String get allowedFileTypesDescription {
    if (allowedFileTypes == null || allowedFileTypes!.isEmpty) {
      return "Semua Format";
    }
    return allowedFileTypes!.map((e) => e.toUpperCase()).join(', ');
  }

  bool isFileTypeAllowed(String extension) {
    if (allowedFileTypes == null || allowedFileTypes!.isEmpty) return true;
    return allowedFileTypes!.contains(extension.toLowerCase().replaceAll('.', ''));
  }

  // PERBAIKAN UTAMA: Proteksi berlapis yang sesungguhnya dari anomali data DB
  factory TugasModel.fromJson(Map<String, dynamic> json) {
    // Fungsi pembantu untuk parsing boolean yang dinamis (aman dari string/int)
    bool parseBool(dynamic value) {
      if (value == null) return false;
      if (value is bool) return value;
      if (value is int) return value == 1;
      if (value is String) return value.toLowerCase() == 'true' || value == '1';
      return false;
    }

    return TugasModel(
      id: json['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      judul: json['judul']?.toString() ?? 'Tugas Tanpa Judul',
      deskripsi: json['deskripsi']?.toString() ?? '',
      deadline: json['deadline']?.toString() ?? DateTime.now().toIso8601String(),
      isSelesai: parseBool(json['isSelesai']),
      
      // Mengembalikan null jika kolom di DB kosong/tidak ada, alih-alih memaksa string default
      mataKuliah: json['mataKuliah']?.toString(),
      dosenNama: json['dosenNama']?.toString(),
      fileName: json['fileName']?.toString(),
      fileType: json['fileType']?.toString(),
      filePath: json['filePath']?.toString(),
      
      fileSize: json['fileSize'] != null
          ? int.tryParse(json['fileSize'].toString())
          : null,
          
      // Mengamankan casting List secara defensif map ke String secara eksplisit
      allowedFileTypes: json['allowedFileTypes'] != null && json['allowedFileTypes'] is List
          ? (json['allowedFileTypes'] as List).map((e) => e.toString()).toList()
          : null,
          
      maxFileSize: json['maxFileSize'] != null
          ? int.tryParse(json['maxFileSize'].toString())
          : 10, // Default maksimal 10MB jika tidak ditentukan
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'judul': judul,
      'deskripsi': deskripsi,
      'deadline': deadline,
      'isSelesai': isSelesai,
      if (mataKuliah != null) 'mataKuliah': mataKuliah,
      if (dosenNama != null) 'dosenNama': dosenNama,
      if (fileName != null) 'fileName': fileName,
      if (fileType != null) 'fileType': fileType,
      if (fileSize != null) 'fileSize': fileSize,
      if (filePath != null) 'filePath': filePath,
      if (allowedFileTypes != null) 'allowedFileTypes': allowedFileTypes,
      if (maxFileSize != null) 'maxFileSize': maxFileSize,
    };
  }

  TugasModel copyWith({
    String? id,
    String? judul,
    String? deskripsi,
    String? deadline,
    bool? isSelesai,
    String? mataKuliah,
    String? dosenNama,
    String? fileName,
    String? fileType,
    int? fileSize,
    String? filePath,
    List<String>? allowedFileTypes,
    int? maxFileSize,
  }) {
    return TugasModel(
      id: id ?? this.id,
      judul: judul ?? this.judul,
      deskripsi: deskripsi ?? this.deskripsi,
      deadline: deadline ?? this.deadline,
      isSelesai: isSelesai ?? this.isSelesai,
      mataKuliah: mataKuliah ?? this.mataKuliah,
      dosenNama: dosenNama ?? this.dosenNama,
      fileName: fileName ?? this.fileName,
      fileType: fileType ?? this.fileType,
      fileSize: fileSize ?? this.fileSize,
      filePath: filePath ?? this.filePath,
      allowedFileTypes: allowedFileTypes ?? this.allowedFileTypes,
      maxFileSize: maxFileSize ?? this.maxFileSize,
    );
  }
}