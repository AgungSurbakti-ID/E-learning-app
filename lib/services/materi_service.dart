import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/materi_model.dart';

class MateriService {
  static const String _keyMateri = 'materi_data';

  Future<List<MateriModel>> getAllMateri() async {
    final prefs = await SharedPreferences.getInstance();

    final String? data = prefs.getString(_keyMateri);

    if (data == null || data.isEmpty) {
      return [];
    }

    final List<dynamic> jsonList = jsonDecode(data);

    return jsonList.map((e) => MateriModel.fromMap(e)).toList();
  }

  Future<void> saveMateri(MateriModel materi) async {
    final prefs = await SharedPreferences.getInstance();

    List<MateriModel> list = await getAllMateri();

    list.add(materi);

    await prefs.setString(
      _keyMateri,
      jsonEncode(
        list.map((e) => e.toMap()).toList(),
      ),
    );
  }

  Future<void> updateMateri(MateriModel materi) async {
    final prefs = await SharedPreferences.getInstance();

    List<MateriModel> list = await getAllMateri();

    final index = list.indexWhere(
      (e) => e.id == materi.id,
    );

    if (index != -1) {
      list[index] = materi;
    }

    await prefs.setString(
      _keyMateri,
      jsonEncode(
        list.map((e) => e.toMap()).toList(),
      ),
    );
  }

  Future<void> deleteMateri(String id) async {
    final prefs = await SharedPreferences.getInstance();

    List<MateriModel> list = await getAllMateri();

    list.removeWhere(
      (e) => e.id == id,
    );

    await prefs.setString(
      _keyMateri,
      jsonEncode(
        list.map((e) => e.toMap()).toList(),
      ),
    );
  }
}
