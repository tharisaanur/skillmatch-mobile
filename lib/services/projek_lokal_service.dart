import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/projek.dart';

class ProjekLokalService {
  ProjekLokalService(this.userId);

  final String userId;
  final _prefs = SharedPreferencesAsync();

  String get _key => 'skillmatch_projek_dibuat_v1_$userId';

  Future<List<Projek>> muat() async {
    final daftar = await _prefs.getStringList(_key) ?? [];
    return [
      for (final data in daftar)
        _baca(jsonDecode(data) as Map<String, dynamic>),
    ];
  }

  Future<void> simpan(List<Projek> daftar) => _prefs.setStringList(_key, [
    for (final projek in daftar)
      jsonEncode({
        'nama': projek.nama,
        'deskripsi': projek.deskripsi,
        'pemilik': projek.pemilik,
        'deadline': projek.deadline.toIso8601String(),
        'anggota': projek.anggota,
        'kapasitas': projek.kapasitas,
        'skills': projek.skills,
        'roles': projek.roles,
        if (projek.dokumen case final dokumen?)
          'dokumen': {'nama': dokumen.nama, 'ukuran': dokumen.ukuran},
      }),
  ]);

  static Projek _baca(Map<String, dynamic> data) {
    final dokumen = data['dokumen'] as Map<String, dynamic>?;
    return Projek(
      data['nama'] as String,
      data['deskripsi'] as String,
      data['pemilik'] as String,
      DateTime.parse(data['deadline'] as String),
      data['anggota'] as int,
      data['kapasitas'] as int,
      List<String>.unmodifiable(data['skills'] as List),
      roles: List<String>.unmodifiable(data['roles'] as List),
      dokumen: dokumen == null
          ? null
          : DokumenProjek(dokumen['nama'] as String, dokumen['ukuran'] as int),
    );
  }
}
