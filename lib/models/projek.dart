import 'dart:typed_data';

class DokumenProjek {
  final String nama;
  final int ukuran;
  final Uint8List? bytes;

  const DokumenProjek(this.nama, this.ukuran, {this.bytes});
}

class Projek {
  final String nama, deskripsi, pemilik;
  final String? id, ownerId;
  final DateTime deadline;
  final int anggota, kapasitas;
  final List<String> skills;
  final List<String> roles;
  final String? kategori, universitasPemilik;
  final DokumenProjek? dokumen;
  const Projek(
    this.nama,
    this.deskripsi,
    this.pemilik,
    this.deadline,
    this.anggota,
    this.kapasitas,
    this.skills, {
    this.roles = const [],
    this.kategori,
    this.id,
    this.ownerId,
    this.universitasPemilik,
    this.dokumen,
  });
  String get tanggal => '${deadline.day}/${deadline.month}/${deadline.year}';

  String tenggat({bool singkat = false}) {
    const bulan = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final nama = bulan[deadline.month - 1];
    final label = singkat && nama.length > 3 ? nama.substring(0, 3) : nama;
    return '${deadline.day} $label ${deadline.year}';
  }

  int jumlahSkillCocok(List<String> user) {
    final milikPengguna = user.map((s) => s.trim().toLowerCase()).toSet();
    return skills
        .where((s) => milikPengguna.contains(s.trim().toLowerCase()))
        .length;
  }

  int cocok(List<String> user) => skills.isEmpty
      ? 0
      : (100 * jumlahSkillCocok(user) / skills.length).round();
}
