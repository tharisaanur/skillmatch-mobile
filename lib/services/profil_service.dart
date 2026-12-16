import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/profil.dart';
import '../models/profil_tambahan.dart';

class ProfilService {
  final supabase = Supabase.instance.client;
  static const bucketFoto = 'foto-profil';

  String get userId {
    final user = supabase.auth.currentUser;
    if (user == null) throw const AuthException('Sesi login telah berakhir.');
    return user.id;
  }

  // Pastikan setiap akun Auth mempunyai baris profil.
  // Akun yang dibuat sebelum trigger profil dipasang akan dibuatkan profilnya
  // saat pertama kali login. RLS membatasi INSERT hanya untuk id pengguna aktif.
  Future<Map<String, dynamic>> _ambilAtauBuatBarisProfil(String id) async {
    final existing = await supabase
        .from('profiles')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (existing != null) return existing;

    final user = supabase.auth.currentUser;
    final metadata = user?.userMetadata ?? <String, dynamic>{};
    final namaMetadata = metadata['nama_lengkap']?.toString().trim() ?? '';
    final bagianEmail = user?.email?.split('@').first.trim() ?? '';
    final namaDasar = namaMetadata.isNotEmpty
        ? namaMetadata
        : (bagianEmail.isNotEmpty ? bagianEmail : 'Pengguna');
    final nama = namaDasar.length > 100
        ? namaDasar.substring(0, 100)
        : namaDasar;

    // ignoreDuplicates menghindari benturan jika trigger signup membuat
    // baris profil tepat pada saat pemeriksaan ini berlangsung.
    await supabase.from('profiles').upsert(
      {'id': id, 'nama_lengkap': nama},
      onConflict: 'id',
      ignoreDuplicates: true,
    );

    final created = await supabase
        .from('profiles')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (created == null) {
      throw StateError(
        'Profil akun belum ditemukan. Jalankan supabase/perbaiki_profil_kosong.sql di Supabase SQL Editor.',
      );
    }
    return created;
  }

  Future<void> pastikanProfilAda() async {
    await _ambilAtauBuatBarisProfil(userId);
  }

  // READ profil dan daftar keahlian pengguna.
  Future<Profil> getProfil() async {
    final id = userId;
    final data = await _ambilAtauBuatBarisProfil(id);
    final rows = await supabase
        .from('user_skills')
        .select('nama')
        .eq('user_id', id)
        .order('nama');
    return Profil.fromJson(
      data,
      rows.map((row) => row['nama'] as String).toList(),
    );
  }

  Future<ProfilTambahan> getProfilTambahan() async {
    final id = userId;
    await _ambilAtauBuatBarisProfil(id);
    final row = await supabase
        .from('profiles')
        .select('universitas, foto_path')
        .eq('id', id)
        .single();
    final path = row['foto_path'] as String?;
    return ProfilTambahan(
      universitas: (row['universitas'] as String?) ?? '',
      fotoPath: path,
      fotoUrl: path == null || path.isEmpty
          ? null
          : supabase.storage.from(bucketFoto).getPublicUrl(path),
    );
  }

  Future<List<String>> getSkills() async {
    final rows = await supabase.from('skills').select('nama');
    const urutan = [
      'UI/UX',
      'Figma',
      'Flutter',
      'Laravel',
      'Firebase',
      'Python',
      'React',
      'SQL',
    ];
    final data = rows.map((row) => row['nama'] as String).toList();
    return [
      ...urutan.where(data.contains),
      ...data.where((s) => !urutan.contains(s)),
    ];
  }

  // CREATE / UPDATE / DELETE pilihan skill secara atomik melalui SQL function.
  Future<void> simpanSkills(List<String> skills) async {
    await supabase.rpc('simpan_skill', params: {'p_skills': skills});
  }

  // UPDATE profil utama.
  Future<bool> updateProfil(
    String nama,
    String? prodi,
    int? semester,
    bool tersedia,
  ) async {
    final diperbarui = await supabase
        .from('profiles')
        .update({
          'nama_lengkap': nama,
          'program_studi': prodi,
          'semester': semester,
          'tersedia': tersedia,
        })
        .eq('id', userId)
        .select('id')
        .maybeSingle();
    return diperbarui != null;
  }

  /// Simpan universitas dan foto profil ke Supabase, bukan SharedPreferences.
  /// Foto baru diunggah terlebih dahulu; foto lama dihapus setelah database
  /// menunjuk ke file baru agar foto tidak hilang saat upload gagal.
  Future<ProfilTambahan> updateProfilTambahan({
    required String universitas,
    Uint8List? fotoBaru,
    String ekstensiFoto = 'jpg',
    bool hapusFoto = false,
  }) async {
    final id = userId;
    await _ambilAtauBuatBarisProfil(id);
    final existing = await supabase
        .from('profiles')
        .select('foto_path')
        .eq('id', id)
        .single();
    final pathLama = existing['foto_path'] as String?;
    String? pathBaru = pathLama;

    if (fotoBaru != null) {
      final ext = ekstensiFoto.toLowerCase() == 'png' ? 'png' : 'jpg';
      final contentType = ext == 'png' ? 'image/png' : 'image/jpeg';
      pathBaru = '$id/avatar_${DateTime.now().millisecondsSinceEpoch}.$ext';
      await supabase.storage.from(bucketFoto).uploadBinary(
        pathBaru,
        fotoBaru,
        fileOptions: FileOptions(
          contentType: contentType,
          cacheControl: '3600',
          upsert: false,
        ),
      );
    } else if (hapusFoto) {
      pathBaru = null;
    }

    try {
      await supabase
          .from('profiles')
          .update({'universitas': universitas.trim(), 'foto_path': pathBaru})
          .eq('id', id)
          .select('id')
          .single();
    } catch (_) {
      if (fotoBaru != null && pathBaru != null) {
        try {
          await supabase.storage.from(bucketFoto).remove([pathBaru]);
        } catch (_) {
          // Pertahankan kesalahan utama dari proses UPDATE.
        }
      }
      rethrow;
    }

    if ((fotoBaru != null || hapusFoto) &&
        pathLama != null &&
        pathLama != pathBaru) {
      try {
        await supabase.storage.from(bucketFoto).remove([pathLama]);
      } catch (_) {
        // Foto baru sudah tersimpan; file lama yang gagal dihapus tidak
        // mengganggu profil dan dapat dibersihkan dari Storage Dashboard.
      }
    }

    return ProfilTambahan(
      universitas: universitas.trim(),
      fotoPath: pathBaru,
      fotoUrl: pathBaru == null
          ? null
          : supabase.storage.from(bucketFoto).getPublicUrl(pathBaru),
    );
  }
}
