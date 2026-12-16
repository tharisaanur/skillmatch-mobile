class Profil {
  final String id;
  final String namaLengkap;
  final String? programStudi;
  final int? semester;
  final bool tersedia;
  final List<String> skills;

  const Profil({
    required this.id,
    required this.namaLengkap,
    this.programStudi,
    this.semester,
    required this.tersedia,
    required this.skills,
  });

  factory Profil.fromJson(Map<String, dynamic> json, List<String> skills) {
    return Profil(
      id: json['id'] as String,
      namaLengkap: json['nama_lengkap'] as String,
      programStudi: json['program_studi'] as String?,
      semester: json['semester'] as int?,
      tersedia: json['tersedia'] as bool,
      skills: skills,
    );
  }
}
