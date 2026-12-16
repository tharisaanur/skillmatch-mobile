import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/profil_tambahan.dart';

class ProfilLokal {
  const ProfilLokal();

  String _key(String id) => 'profil_tambahan_$id';

  Future<ProfilTambahan> baca(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_key(id));
    if (data == null) return const ProfilTambahan();
    try {
      final json = jsonDecode(data) as Map<String, dynamic>;
      final foto = json['foto'] as String?;
      return ProfilTambahan(
        universitas: (json['universitas'] as String?) ?? '',
        foto: foto == null ? null : base64Decode(foto),
      );
    } on FormatException {
      return const ProfilTambahan();
    } on TypeError {
      return const ProfilTambahan();
    }
  }

  Future<void> simpan(String id, ProfilTambahan tambahan) async {
    final prefs = await SharedPreferences.getInstance();
    final foto = tambahan.foto;
    final berhasil = tambahan.universitas.isEmpty && foto == null
        ? await prefs.remove(_key(id))
        : await prefs.setString(
            _key(id),
            jsonEncode({
              'universitas': tambahan.universitas,
              'foto': foto == null ? null : base64Encode(foto),
            }),
          );
    if (!berhasil) throw StateError('Gagal menyimpan profil pada perangkat.');
  }
}
