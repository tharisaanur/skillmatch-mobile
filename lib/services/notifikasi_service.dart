import 'package:supabase_flutter/supabase_flutter.dart';

class PermintaanMasuk {
  const PermintaanMasuk({
    required this.id,
    required this.projectId,
    required this.namaProjek,
    required this.namaPemohon,
    required this.waktu,
    this.fotoUrl,
    this.universitas,
    this.programStudi,
    this.semester,
    this.tersedia,
    this.skills = const [],
  });

  final String id;
  final String projectId;
  final String namaProjek;
  final String namaPemohon;
  final DateTime waktu;
  final String? fotoUrl;
  final String? universitas;
  final String? programStudi;
  final int? semester;
  final bool? tersedia;
  final List<String> skills;
}

class NotifikasiService {
  final supabase = Supabase.instance.client;

  Future<List<PermintaanMasuk>> muatPermintaanMasuk() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return [];

    final projekRows = await supabase
        .from('projects')
        .select('id,nama')
        .eq('owner_id', userId);
    if (projekRows.isEmpty) return [];

    final namaProjek = <String, String>{
      for (final row in projekRows)
        row['id'] as String: row['nama'] as String? ?? 'Proyek',
    };
    final projectIds = namaProjek.keys.toList();

    final requestRows = await supabase
        .from('project_join_requests')
        .select('id,project_id,applicant_id,created_at')
        .eq('status', 'pending')
        .inFilter('project_id', projectIds)
        .order('created_at', ascending: false);
    if (requestRows.isEmpty) return [];

    final applicantIds = requestRows
        .map<String>((row) => row['applicant_id'] as String)
        .toSet()
        .toList();
    final profileRows = await supabase
        .from('profiles')
        .select('id,nama_lengkap,program_studi,semester,tersedia,universitas,foto_path')
        .inFilter('id', applicantIds);
    final profiles = <String, Map<String, dynamic>>{
      for (final row in profileRows)
        row['id'] as String: Map<String, dynamic>.from(row),
    };

    final skillRows = await supabase
        .from('user_skills')
        .select('user_id,nama')
        .inFilter('user_id', applicantIds)
        .order('nama');
    final skillsByUser = <String, List<String>>{};
    for (final row in skillRows) {
      final id = row['user_id'] as String;
      skillsByUser.putIfAbsent(id, () => []).add(row['nama'] as String);
    }

    final hasil = <PermintaanMasuk>[];
    for (final row in requestRows) {
      final applicantId = row['applicant_id'] as String;
      final profile = profiles[applicantId];
      if (profile == null) continue;
      final fotoPath = profile['foto_path'] as String?;
      final fotoUrl = fotoPath == null || fotoPath.isEmpty
          ? null
          : supabase.storage.from('foto-profil').getPublicUrl(fotoPath);
      final rawWaktu = row['created_at'] as String?;
      hasil.add(
        PermintaanMasuk(
          id: row['id'] as String,
          projectId: row['project_id'] as String,
          namaProjek: namaProjek[row['project_id']] ?? 'Proyek',
          namaPemohon: profile['nama_lengkap'] as String? ?? 'Mahasiswa',
          waktu: rawWaktu == null ? DateTime.now() : DateTime.parse(rawWaktu),
          fotoUrl: fotoUrl,
          universitas: profile['universitas'] as String?,
          programStudi: profile['program_studi'] as String?,
          semester: (profile['semester'] as num?)?.toInt(),
          tersedia: profile['tersedia'] as bool?,
          skills: List<String>.unmodifiable(skillsByUser[applicantId] ?? const []),
        ),
      );
    }
    return hasil;
  }

  Future<void> tinjauPermintaan({
    required String requestId,
    required bool terima,
  }) async {
    await supabase.rpc(
      'tinjau_permintaan_gabung',
      params: {
        'p_permintaan_id': requestId,
        'p_keputusan': terima ? 'terima' : 'tolak',
      },
    );
  }
}
