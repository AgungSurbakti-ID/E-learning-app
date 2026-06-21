// lib/models/materi_model.dart
import 'package:flutter/material.dart';

class MateriModel {
  final String id;
  final String judulMateri;
  final String deskripsi;
  final String konten;
  final String dosenId;
  final String dosenNama;
  final String mataKuliah;
  final DateTime tanggalUpload;
  final String? fileName;
  final String? filePath; // Path file lokal atau URL
  final String? fileType; // 'pdf', 'doc', 'image', 'code', 'zip', dll
  final int? fileSize; // Ukuran file dalam bytes

  MateriModel({
    required this.id,
    required this.judulMateri,
    required this.deskripsi,
    required this.konten,
    required this.dosenId,
    required this.dosenNama,
    required this.mataKuliah,
    required this.tanggalUpload,
    this.fileName,
    this.filePath,
    this.fileType,
    this.fileSize,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'judulMateri': judulMateri,
      'deskripsi': deskripsi,
      'konten': konten,
      'dosenId': dosenId,
      'dosenNama': dosenNama,
      'mataKuliah': mataKuliah,
      'tanggalUpload': tanggalUpload.toIso8601String(),
      'fileName': fileName,
      'filePath': filePath,
      'fileType': fileType,
      'fileSize': fileSize,
    };
  }

  factory MateriModel.fromMap(Map<String, dynamic> map) {
    return MateriModel(
      id: map['id'],
      judulMateri: map['judulMateri'],
      deskripsi: map['deskripsi'],
      konten: map['konten'],
      dosenId: map['dosenId'],
      dosenNama: map['dosenNama'],
      mataKuliah: map['mataKuliah'],
      tanggalUpload: DateTime.parse(map['tanggalUpload']),
      fileName: map['fileName'],
      filePath: map['filePath'],
      fileType: map['fileType'],
      fileSize: map['fileSize'],
    );
  }
}

// lib/models/tugas_model.dart

class TugasModel {
  final String id;
  final String judulTugas;
  final String deskripsi;
  final String dosenId;
  final String dosenNama;
  final String mataKuliah;
  final DateTime tanggalUpload;
  final DateTime deadline;
  final String?
      fileName; // File lampiran dari dosen (contoh tugas, template, dll)
  final String? filePath; // Path file lampiran dosen
  final String? fileType; // Tipe file lampiran dosen
  final int? fileSize; // Ukuran file lampiran dosen
  final List<String>?
      allowedFileTypes; // Tipe file yang diperbolehkan untuk mahasiswa upload
  final int? maxFileSize; // Maksimal ukuran file dalam MB (default 10MB)

  TugasModel({
    required this.id,
    required this.judulTugas,
    required this.deskripsi,
    required this.dosenId,
    required this.dosenNama,
    required this.mataKuliah,
    required this.tanggalUpload,
    required this.deadline,
    this.fileName,
    this.filePath,
    this.fileType,
    this.fileSize,
    this.allowedFileTypes,
    this.maxFileSize,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'judulTugas': judulTugas,
      'deskripsi': deskripsi,
      'dosenId': dosenId,
      'dosenNama': dosenNama,
      'mataKuliah': mataKuliah,
      'tanggalUpload': tanggalUpload.toIso8601String(),
      'deadline': deadline.toIso8601String(),
      'fileName': fileName,
      'filePath': filePath,
      'fileType': fileType,
      'fileSize': fileSize,
      'allowedFileTypes': allowedFileTypes,
      'maxFileSize': maxFileSize,
    };
  }

  factory TugasModel.fromMap(Map<String, dynamic> map) {
    return TugasModel(
      id: map['id'],
      judulTugas: map['judulTugas'],
      deskripsi: map['deskripsi'],
      dosenId: map['dosenId'],
      dosenNama: map['dosenNama'],
      mataKuliah: map['mataKuliah'],
      tanggalUpload: DateTime.parse(map['tanggalUpload']),
      deadline: DateTime.parse(map['deadline']),
      fileName: map['fileName'],
      filePath: map['filePath'],
      fileType: map['fileType'],
      fileSize: map['fileSize'],
      allowedFileTypes: map['allowedFileTypes'] != null
          ? List<String>.from(map['allowedFileTypes'])
          : null,
      maxFileSize: map['maxFileSize'],
    );
  }

  // Helper untuk mendapatkan daftar ekstensi file yang diizinkan
  List<String> get allowedExtensions {
    if (allowedFileTypes == null || allowedFileTypes!.isEmpty) {
      return [
        'pdf',
        'doc',
        'docx',
        'jpg',
        'jpeg',
        'png',
        'zip',
        'rar',
        'txt',
        'dart',
        'py',
        'java',
        'cpp'
      ];
    }
    return allowedFileTypes!;
  }

  // Helper untuk mengecek apakah tipe file diizinkan
  bool isFileTypeAllowed(String extension) {
    return allowedExtensions.contains(extension.toLowerCase());
  }

  // Helper untuk mendapatkan deskripsi tipe file yang diizinkan
  String get allowedFileTypesDescription {
    if (allowedFileTypes == null || allowedFileTypes!.isEmpty) {
      return 'Semua format (PDF, DOC, Gambar, ZIP, Kode)';
    }
    return allowedFileTypes!.join(', ').toUpperCase();
  }
}

class PengumpulanTugasModel {
  final String id;
  final String tugasId;
  final String mahasiswaId;
  final String mahasiswaNama;
  final String jawaban; // Text jawaban/keterangan
  final String? fileName; // Nama file yang diupload
  final String? filePath; // Path file lokal atau URL
  final String? fileType; // 'pdf', 'doc', 'image', 'code', 'zip', dll
  final int? fileSize; // Ukuran file dalam bytes
  final DateTime tanggalKumpul;
  String? nilai;
  String? feedback;

  PengumpulanTugasModel({
    required this.id,
    required this.tugasId,
    required this.mahasiswaId,
    required this.mahasiswaNama,
    required this.jawaban,
    this.fileName,
    this.filePath,
    this.fileType,
    this.fileSize,
    required this.tanggalKumpul,
    this.nilai,
    this.feedback,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tugasId': tugasId,
      'mahasiswaId': mahasiswaId,
      'mahasiswaNama': mahasiswaNama,
      'jawaban': jawaban,
      'fileName': fileName,
      'filePath': filePath,
      'fileType': fileType,
      'fileSize': fileSize,
      'tanggalKumpul': tanggalKumpul.toIso8601String(),
      'nilai': nilai,
      'feedback': feedback,
    };
  }

  factory PengumpulanTugasModel.fromMap(Map<String, dynamic> map) {
    return PengumpulanTugasModel(
      id: map['id'],
      tugasId: map['tugasId'],
      mahasiswaId: map['mahasiswaId'],
      mahasiswaNama: map['mahasiswaNama'],
      jawaban: map['jawaban'],
      fileName: map['fileName'],
      filePath: map['filePath'],
      fileType: map['fileType'],
      fileSize: map['fileSize'],
      tanggalKumpul: DateTime.parse(map['tanggalKumpul']),
      nilai: map['nilai'],
      feedback: map['feedback'],
    );
  }

  // Helper untuk mengecek apakah ada file yang diupload
  bool get hasFile => fileName != null && fileName!.isNotEmpty;

  // Helper untuk mendapatkan ukuran file dalam format readable
  String get fileSizeReadable {
    if (fileSize == null) return '-';
    if (fileSize! < 1024) return '${fileSize}B';
    if (fileSize! < 1024 * 1024)
      return '${(fileSize! / 1024).toStringAsFixed(1)}KB';
    return '${(fileSize! / (1024 * 1024)).toStringAsFixed(1)}MB';
  }

  // Helper untuk mendapatkan icon berdasarkan tipe file
  IconData get fileIcon {
    switch (fileType?.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'doc':
      case 'docx':
        return Icons.description;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
        return Icons.image;
      case 'zip':
      case 'rar':
        return Icons.folder_zip;
      case 'dart':
      case 'py':
      case 'java':
      case 'cpp':
      case 'js':
      case 'html':
      case 'css':
        return Icons.code;
      default:
        return Icons.insert_drive_file;
    }
  }

  // Helper untuk mendapatkan warna berdasarkan tipe file
  Color get fileColor {
    switch (fileType?.toLowerCase()) {
      case 'pdf':
        return Colors.red;
      case 'doc':
      case 'docx':
        return Colors.blue;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
        return Colors.green;
      case 'zip':
      case 'rar':
        return Colors.orange;
      case 'dart':
      case 'py':
      case 'java':
      case 'cpp':
      case 'js':
      case 'html':
      case 'css':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }
}