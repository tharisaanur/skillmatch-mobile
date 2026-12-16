import 'package:flutter/material.dart';

import '../models/projek.dart';
import '../widgets/projek_ui.dart';

class DetailProjekPage extends StatefulWidget {
  final Projek projek;
  final List<String> skills;
  final Future<bool> Function()? onGabung;
  final String statusGabung;

  const DetailProjekPage({
    super.key,
    required this.projek,
    required this.skills,
    this.onGabung,
    this.statusGabung = 'Diajukan',
  });

  @override
  State<DetailProjekPage> createState() => _DetailProjekPageState();
}

class _DetailProjekPageState extends State<DetailProjekPage> {
  bool _memprosesGabung = false;
  Projek get projek => widget.projek;
  List<String> get skills => widget.skills;
  Future<bool> Function()? get onGabung => widget.onGabung;

  Future<void> _ajukan() async {
    if (_memprosesGabung || onGabung == null) return;
    setState(() => _memprosesGabung = true);
    try {
      final berhasil = await onGabung!();
      if (mounted && berhasil) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _memprosesGabung = false);
    }
  }

  Widget _judul(String teks) =>
      Text(teks, style: teksProjek(16, bobot: FontWeight.w700));

  Widget _chip(String teks, {bool kategori = false}) => DecoratedBox(
    decoration: BoxDecoration(
      color: kategori ? const Color(0xFFB9DBFA) : const Color(0xFFDBE8FA),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      child: Text(
        teks,
        style: teksProjek(
          12,
          warna: kategori ? const Color(0xFF334D61) : projekAbu,
        ),
      ),
    ),
  );

  Widget _keahlian(List<String> nilai) => Wrap(
    spacing: 8,
    runSpacing: 6,
    children: [for (final item in nilai) _chip(item)],
  );

  Widget _kecocokan() {
    final jumlah = projek.jumlahSkillCocok(skills);
    const mint = Color(0xFF73F4E1);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: projekHijau,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          const Positioned(
            right: -5,
            top: -12,
            child: ExcludeSemantics(
              child: Icon(
                Icons.auto_awesome,
                size: 88,
                color: Color(0x2673F4E1),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 15, 10),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 24,
                  backgroundColor: mint,
                  foregroundColor: Color(0xFF004A43),
                  child: Icon(Icons.verified_outlined, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          Text(
                            '${projek.cocok(skills)}%',
                            style: teksProjek(
                              20,
                              bobot: FontWeight.w700,
                              warna: Colors.white,
                            ),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: mint,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 2,
                              ),
                              child: Text(
                                'Cocok',
                                style: teksProjek(11, bobot: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${projek.nama}: $jumlah dari ${projek.skills.length} keahlian sesuai',
                        style: teksProjek(
                          12,
                          warna: const Color(0xFFBCF8F0),
                          tinggi: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tim() {
    final inisial = projek.pemilik
        .trim()
        .split(RegExp(r'\s+'))
        .where((kata) => kata.isNotEmpty)
        .take(2)
        .map((kata) => kata.characters.first.toUpperCase())
        .join();
    final universitas = projek.universitasPemilik;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 4,
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _judul('Kenalan dengan tim'),
              Text(
                '${projek.anggota} dari ${projek.kapasitas} anggota',
                style: teksProjek(12, warna: projekAbu),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            CircleAvatar(
              backgroundColor: const Color(0xFFEEF2FF),
              foregroundColor: projekBiru,
              radius: 22,
              child: inisial.isEmpty
                  ? const Icon(Icons.person_outline)
                  : Text(inisial, style: teksProjek(14, warna: projekBiru)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    projek.pemilik,
                    style: teksProjek(14, bobot: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    universitas == null
                        ? 'Pemilik proyek'
                        : 'Pemilik proyek · $universitas',
                    style: teksProjek(12, warna: projekAbu),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: projekLatar,
    appBar: AppBar(
      backgroundColor: projekLatar,
      surfaceTintColor: Colors.transparent,
      foregroundColor: projekTeks,
      toolbarHeight: 91,
      leadingWidth: 72,
      leading: Transform.translate(
        offset: const Offset(0, 10),
        child: const BackButton(),
      ),
      title: Transform.translate(
        offset: const Offset(0, 10),
        child: Text(
          'Detail proyek',
          style: teksProjek(14, bobot: FontWeight.w600),
        ),
      ),
    ),
    body: SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(25, 8, 23, 20),
            children: [
              if (projek.kategori case final kategori?) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: _chip(kategori.toUpperCase(), kategori: true),
                ),
                const SizedBox(height: 6),
              ],
              Text(projek.nama, style: teksProjek(26, bobot: FontWeight.w700)),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.schedule_outlined,
                    size: 20,
                    color: projekAbu,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      'Tenggat Waktu: ${projek.tenggat()}',
                      style: teksProjek(12, warna: projekAbu),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _kecocokan(),
              const SizedBox(height: 20),
              _judul('Detail Projek'),
              const SizedBox(height: 8),
              Text(
                projek.deskripsi,
                style: teksProjek(14, warna: projekAbu, tinggi: 1.57),
              ),
              const SizedBox(height: 16),
              _judul('Role yang dibutuhkan'),
              const SizedBox(height: 12),
              if (projek.roles.isEmpty)
                Text(
                  'Belum ada role yang dicantumkan.',
                  style: teksProjek(12, warna: projekAbu),
                )
              else
                _keahlian(projek.roles),
              const SizedBox(height: 10),
              _judul('Keahlian yang dibutuhkan'),
              const SizedBox(height: 8),
              if (projek.skills.isEmpty)
                Text(
                  'Belum ada keahlian yang dicantumkan.',
                  style: teksProjek(12, warna: projekAbu),
                )
              else
                _keahlian(projek.skills),
              const SizedBox(height: 16),
              _tim(),
            ],
          ),
        ),
      ),
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(25, 10, 23, 22),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 602),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ElevatedButton(
                style: tombolProjek(52),
                onPressed: onGabung == null || _memprosesGabung ? null : _ajukan,
                child: Text(
                  _memprosesGabung
                      ? 'Mengirim pengajuan…'
                      : onGabung == null
                          ? widget.statusGabung
                          : 'Ajukan bergabung',
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Kamu akan bergabung setelah pemilik proyek menyetujui pengajuanmu.',
                style: teksProjek(12, warna: projekAbu, tinggi: 1.5),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
