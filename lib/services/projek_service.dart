import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/projek.dart';

class StatistikSkillMatch {
  const StatistikSkillMatch({
    required this.jumlahPengguna,
    required this.jumlahProgramStudi,
    required this.jumlahProjek,
  });

  final int jumlahPengguna;
  final int jumlahProgramStudi;
  final int jumlahProjek;

  factory StatistikSkillMatch.fromJson(Map<String, dynamic> json) {
    int baca(String key) => (json[key] as num?)?.toInt() ?? 0;
    return StatistikSkillMatch(
      jumlahPengguna: baca('jumlah_pengguna'),
      jumlahProgramStudi: baca('jumlah_program_studi'),
      jumlahProjek: baca('jumlah_projek'),
    );
  }
}

class StatusProjekPengguna {
  const StatusProjekPengguna({
    required this.anggota,
    required this.menunggu,
  });

  final Set<String> anggota;
  final Set<String> menunggu;
}

class AnggotaProyek {
  const AnggotaProyek({
    required this.userId,
    required this.nama,
    required this.jenis,
    this.universitas,
  });

  final String userId;
  final String nama;
  final String jenis;
  final String? universitas;
}

class ProjekService {
  final supabase = Supabase.instance.client;

  static const _pilihanKolom =
      'id,owner_id,nama,deskripsi,deadline,kapasitas,member_count,skills,roles,kategori,status,created_at,'
      'pemilik:profiles!projects_owner_id_fkey(nama_lengkap,universitas)';

  String get _userId {
    final id = supabase.auth.currentUser?.id;
    if (id == null) throw const AuthException('Silakan login kembali.');
    return id;
  }

  Future<StatistikSkillMatch> muatStatistik() async {
    final hasil = await supabase.rpc('statistik_dashboard');
    if (hasil is! Map) {
      throw const FormatException('Format statistik dari server tidak sesuai.');
    }
    return StatistikSkillMatch.fromJson(Map<String, dynamic>.from(hasil));
  }

  Future<List<Projek>> muatProjekJelajahi() async {
    final rows = await supabase
        .from('projects')
        .select(_pilihanKolom)
        .eq('status', 'aktif')
        .order('created_at', ascending: false);
    return rows.map<Projek>((row) => _dariBaris(Map<String, dynamic>.from(row))).toList();
  }

  Future<List<Projek>> muatProjekDibuat(String userId) async {
    final rows = await supabase
        .from('projects')
        .select(_pilihanKolom)
        .eq('owner_id', userId)
        .order('created_at', ascending: false);
    return rows.map<Projek>((row) => _dariBaris(Map<String, dynamic>.from(row))).toList();
  }

  Future<List<Projek>> muatProjekDiikuti(String userId) async {
    final memberships = await supabase
        .from('project_members')
        .select('project_id')
        .eq('user_id', userId);
    final ids = memberships
        .map<String>((row) => row['project_id'] as String)
        .toSet()
        .toList();
    if (ids.isEmpty) return [];

    final rows = await supabase
        .from('projects')
        .select(_pilihanKolom)
        .inFilter('id', ids)
        .order('created_at', ascending: false);
    return rows
        .map<Projek>((row) => _dariBaris(Map<String, dynamic>.from(row)))
        .where((projek) => projek.ownerId != userId)
        .toList();
  }

  Future<List<AnggotaProyek>> muatAnggotaProyek(String projectId) async {
    final memberships = await supabase
        .from('project_members')
        .select('user_id,jenis_anggota')
        .eq('project_id', projectId)
        .order('joined_at');
    if (memberships.isEmpty) return [];

    final userIds = memberships
        .map<String>((row) => row['user_id'] as String)
        .toSet()
        .toList();
    final profiles = await supabase
        .from('profiles')
        .select('id,nama_lengkap,universitas')
        .inFilter('id', userIds);
    final profilById = <String, Map<String, dynamic>>{
      for (final row in profiles)
        row['id'] as String: Map<String, dynamic>.from(row),
    };

    return memberships.map<AnggotaProyek>((row) {
      final id = row['user_id'] as String;
      final profil = profilById[id] ?? const <String, dynamic>{};
      return AnggotaProyek(
        userId: id,
        nama: profil['nama_lengkap'] as String? ?? 'Mahasiswa',
        jenis: row['jenis_anggota'] as String? ?? 'anggota',
        universitas: profil['universitas'] as String?,
      );
    }).toList();
  }

  Future<StatusProjekPengguna> muatStatusProjekPengguna() async {
    final userId = _userId;
    final anggotaRows = await supabase
        .from('project_members')
        .select('project_id')
        .eq('user_id', userId);
    final pengajuanRows = await supabase
        .from('project_join_requests')
        .select('project_id')
        .eq('applicant_id', userId)
        .eq('status', 'pending');

    return StatusProjekPengguna(
      anggota: anggotaRows.map<String>((row) => row['project_id'] as String).toSet(),
      menunggu: pengajuanRows.map<String>((row) => row['project_id'] as String).toSet(),
    );
  }

  Future<void> buatProjek(Projek projek) async {
    await supabase.rpc(
      'buat_projek',
      params: {
        'p_nama': projek.nama,
        'p_deskripsi': projek.deskripsi,
        'p_deadline': _tanggalDatabase(projek.deadline),
        'p_kapasitas': projek.kapasitas,
        'p_skills': projek.skills,
        'p_roles': projek.roles,
      },
    );
  }

  Future<void> ajukanGabung(String projectId) async {
    await supabase.rpc(
      'ajukan_gabung_projek',
      params: {'p_project_id': projectId},
    );
  }

  Projek _dariBaris(Map<String, dynamic> row) {
    final pemilikData = row['pemilik'];
    final pemilik = pemilikData is Map
        ? Map<String, dynamic>.from(pemilikData)
        : <String, dynamic>{};
    final skills = row['skills'] is List
        ? (row['skills'] as List).map((value) => value.toString()).toList()
        : <String>[];
    final roles = row['roles'] is List
        ? (row['roles'] as List).map((value) => value.toString()).toList()
        : <String>[];

    return Projek(
      row['nama'] as String? ?? 'Proyek tanpa nama',
      row['deskripsi'] as String? ?? '',
      pemilik['nama_lengkap'] as String? ?? 'Mahasiswa',
      DateTime.parse(row['deadline'] as String),
      (row['member_count'] as num?)?.toInt() ?? 0,
      (row['kapasitas'] as num?)?.toInt() ?? 1,
      List<String>.unmodifiable(skills),
      roles: List<String>.unmodifiable(roles),
      kategori: row['kategori'] as String?,
      universitasPemilik: pemilik['universitas'] as String?,
      id: row['id'] as String?,
      ownerId: row['owner_id'] as String?,
    );
  }

  String _tanggalDatabase(DateTime tanggal) =>
      '${tanggal.year.toString().padLeft(4, '0')}-'
      '${tanggal.month.toString().padLeft(2, '0')}-'
      '${tanggal.day.toString().padLeft(2, '0')}';
}
