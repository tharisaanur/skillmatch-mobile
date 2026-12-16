import 'package:flutter/material.dart';

import '../widgets/ui.dart';

enum KeputusanGabung { terima, tolak }

class RiwayatProjekGabung {
  const RiwayatProjekGabung({
    required this.nama,
    this.deskripsi,
    this.pemilik = false,
  });

  final String nama;
  final String? deskripsi;
  final bool pemilik;
}

class PermintaanGabung {
  const PermintaanGabung({
    required this.nama,
    this.namaProjek,
    this.email,
    this.kecocokan,
    this.fotoUrl,
    this.universitas,
    this.programStudi,
    this.semester,
    this.skills = const [],
    this.tersedia,
    this.riwayat = const [],
  }) : assert(kecocokan == null || (kecocokan >= 0 && kecocokan <= 100));

  final String nama;
  final String? namaProjek;
  final String? email;
  final int? kecocokan;
  final String? fotoUrl;
  final String? universitas;
  final String? programStudi;
  final int? semester;
  final List<String> skills;
  final bool? tersedia;
  final List<RiwayatProjekGabung> riwayat;
}

class PermintaanGabungPage extends StatelessWidget {
  const PermintaanGabungPage({super.key, required this.permintaan});

  final PermintaanGabung permintaan;

  static const _latar = Color(0xFFF3F7FC);
  static const _garis = Color(0xFFCFD6DA);
  static const _teks = Color(0xFF16191B);
  static const _hijau = Color(0xFF258951);
  static const _biru = Color(0xFF104DAC);
  static const _merah = Color(0xFFB5483B);

  @override
  Widget build(BuildContext context) {
    final programStudi = permintaan.programStudi?.trim() ?? '';
    final semester = permintaan.semester;
    final topikStudi = switch ((programStudi, semester)) {
      ('', null) => '',
      ('', final int nomor) => 'Semester $nomor',
      (final nama, null) => nama,
      (final nama, final int nomor) => '$nama (semester $nomor)',
    };

    return Scaffold(
      backgroundColor: _latar,
      appBar: AppBar(
        backgroundColor: _latar,
        surfaceTintColor: Colors.transparent,
        foregroundColor: gelap,
        centerTitle: true,
        toolbarHeight: 66,
        leadingWidth: 72,
        leading: Navigator.canPop(context)
            ? Transform.translate(
                offset: const Offset(0, 6),
                child: const BackButton(),
              )
            : null,
        title: Transform.translate(
          offset: const Offset(0, 6),
          child: const Text(
            'Permintaan Gabung',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(23, 12, 29, 20),
              children: [
                _kartu([
                  if ((permintaan.namaProjek ?? '').trim().isNotEmpty) ...[
                    _bidang([
                      _label('PERMINTAAN UNTUK PROYEK'),
                      const SizedBox(height: 3),
                      Text(
                        permintaan.namaProjek!,
                        style: const TextStyle(
                          color: _teks,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ]),
                    const SizedBox(height: 12),
                  ],
                  _pemohon(),
                  const SizedBox(height: 18),
                  _aksi(context),
                ]),
                const SizedBox(height: 14),
                _kartu([
                  _judul('Informasi Akun & Skill'),
                  const SizedBox(height: 10),
                  _informasi('Universitas', _nilai(permintaan.universitas)),
                  const SizedBox(height: 7),
                  _informasi('Program Studi & Semester', _nilai(topikStudi)),
                  const SizedBox(height: 7),
                  _bidang([
                    _label('KEAHLIAN UTAMA'),
                    const SizedBox(height: 4),
                    if (permintaan.skills.isEmpty)
                      const Text('Belum ada keahlian.'),
                    if (permintaan.skills.isNotEmpty)
                      Wrap(
                        spacing: 5,
                        runSpacing: 5,
                        children: permintaan.skills.map(_skill).toList(),
                      ),
                  ]),
                ]),
                const SizedBox(height: 14),
                _kartu([
                  _judul('Status & Riwayat Projek'),
                  const SizedBox(height: 10),
                  _bidang([
                    _label('Status Pencarian Tim'),
                    const SizedBox(height: 2),
                    _status(),
                  ]),
                  const SizedBox(height: 10),
                  _label('PROJEK YANG DIBUAT/DIIKUTI'),
                  const SizedBox(height: 5),
                  if (permintaan.riwayat.isEmpty)
                    _bidang([const Text('Belum ada riwayat projek.')]),
                  for (final (index, item) in permintaan.riwayat.indexed) ...[
                    if (index > 0) const SizedBox(height: 6),
                    _projek(item),
                  ],
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _nilai(String? value) =>
      value == null || value.trim().isEmpty ? 'Belum diisi' : value;

  Widget _pemohon() {
    final fotoUrl = permintaan.fotoUrl?.trim();
    final kecocokan = permintaan.kecocokan;
    const avatarKosong = ColoredBox(
      color: Color(0xFFE5EEFB),
      child: Center(child: Icon(Icons.person_outline, size: 32, color: _biru)),
    );
    return Row(
      children: [
        SizedBox.square(
          dimension: 66,
          child: ClipOval(
            child: fotoUrl == null || fotoUrl.isEmpty
                ? avatarKosong
                : Image.network(
                    fotoUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => avatarKosong,
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (kecocokan != null) ...[
                _lencana('$kecocokan% Cocok dengan Projek Kamu', _hijau),
                const SizedBox(height: 5),
              ],
              _judul(permintaan.nama),
              if ((permintaan.email ?? '').trim().isNotEmpty)
                Text(
                  permintaan.email!,
                  style: const TextStyle(fontSize: 12, color: abu),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _aksi(BuildContext context) => Row(
    children: [
      Expanded(
        child: OutlinedButton(
          onPressed: () => Navigator.pop(context, KeputusanGabung.tolak),
          style: OutlinedButton.styleFrom(
            foregroundColor: _merah,
            backgroundColor: const Color(0xFFFBECE9),
            side: const BorderSide(color: Color(0xFFD4A399)),
            minimumSize: const Size(0, 44),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: 0,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text('Tolak', textAlign: TextAlign.center),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: ElevatedButton(
          onPressed: () => Navigator.pop(context, KeputusanGabung.terima),
          style: ElevatedButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: _biru,
            minimumSize: const Size(0, 44),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: 0,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text('Terima Join Tim', textAlign: TextAlign.center),
        ),
      ),
    ],
  );

  Widget _kartu(List<Widget> isi) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _bingkai(radius: 18),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: isi),
  );

  Widget _bidang(List<Widget> isi) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: _bingkai(radius: 9),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: isi),
  );

  BoxDecoration _bingkai({
    required double radius,
    Color warna = Colors.white,
  }) => BoxDecoration(
    color: warna,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: _garis),
  );

  Widget _judul(String value) => Text(
    value,
    style: const TextStyle(
      color: _teks,
      fontSize: 17,
      fontWeight: FontWeight.w700,
    ),
  );

  Widget _label(String value) => Text(
    value,
    style: const TextStyle(
      color: _teks,
      fontSize: 12,
      height: 1.25,
      fontWeight: FontWeight.w600,
    ),
  );

  Widget _informasi(String label, String value) => _bidang([
    _label(label),
    const SizedBox(height: 2),
    Text(
      value,
      style: const TextStyle(
        color: _teks,
        fontSize: 14,
        height: 1.36,
        fontWeight: FontWeight.w700,
      ),
    ),
  ]);

  Widget _status() {
    final tersedia = permintaan.tersedia;
    return Row(
      children: [
        if (tersedia != null) ...[
          Icon(Icons.circle, size: 11, color: tersedia ? _hijau : abu),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            switch (tersedia) {
              true => 'Aktif Mencari Projek',
              false => 'Tidak Mencari Projek',
              null => 'Belum diisi',
            },
            style: const TextStyle(
              color: _teks,
              fontSize: 14,
              height: 1.36,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _skill(String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
    decoration: _bingkai(radius: 9, warna: const Color(0xFFF2F5FA)),
    child: Text(
      value,
      style: const TextStyle(
        color: _teks,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      ),
    ),
  );

  Widget _lencana(String value, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(7),
    ),
    child: Text(
      value,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 11,
        height: 1.2,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _projek(RiwayatProjekGabung item) => _bidang([
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            item.nama,
            style: const TextStyle(
              color: _teks,
              fontSize: 14,
              height: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 8),
        _lencana(
          item.pemilik ? 'OWNER' : 'ANGGOTA',
          item.pemilik ? const Color(0xFF365C44) : const Color(0xFF49636A),
        ),
      ],
    ),
    if ((item.deskripsi ?? '').trim().isNotEmpty)
      Text(
        item.deskripsi!,
        style: const TextStyle(color: _teks, fontSize: 11, height: 1.15),
      ),
  ]);
}
