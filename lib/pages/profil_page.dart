import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profil.dart';
import '../models/profil_tambahan.dart';
import '../services/profil_service.dart';
import '../widgets/profil_ui.dart';
import '../widgets/ui.dart';
import 'edit_profil_page.dart';

class ProfilPage extends StatefulWidget {
  final Profil profil;
  final ValueChanged<Profil> onUpdated;
  final Future<void> Function() onLogout;
  final VoidCallback onOpenProjects;
  final int jumlahProjek;
  final int jumlahProjekDiikuti;

  const ProfilPage({
    super.key,
    required this.profil,
    required this.onUpdated,
    required this.onLogout,
    required this.onOpenProjects,
    this.jumlahProjek = 0,
    this.jumlahProjekDiikuti = 0,
  });

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  late Future<ProfilTambahan> _tambahan = ProfilService().getProfilTambahan();
  bool _logout = false;

  Profil get _profil => widget.profil;
  String get _email => Supabase.instance.client.auth.currentUser?.email ?? '';

  @override
  void didUpdateWidget(covariant ProfilPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profil.id != _profil.id) {
      _tambahan = ProfilService().getProfilTambahan();
    }
  }

  Future<void> _edit(ProfilTambahan tambahan) async {
    final perubahan = await Navigator.push<HasilEditProfil>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            EditProfilPage(profil: _profil, email: _email, tambahan: tambahan),
      ),
    );
    if (!mounted || perubahan == null) return;
    setState(() => _tambahan = Future.value(perubahan.tambahan));
    pesan(context, 'Profil berhasil diperbarui.');
    widget.onUpdated(perubahan.profil);
  }

  Future<void> _keluar() async {
    setState(() => _logout = true);
    try {
      await widget.onLogout();
    } finally {
      if (mounted) setState(() => _logout = false);
    }
  }

  Widget _identitas(ProfilTambahan tambahan, {required bool dapatEdit}) =>
      KartuProfil(
        child: Column(
          children: [
            Row(
              children: [
                AvatarProfil(
                  foto: tambahan.foto,
                  fotoUrl: tambahan.fotoUrl,
                  tooltip: 'Edit profil',
                  onTap: dapatEdit ? () => _edit(tambahan) : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          border: Border.all(color: const Color(0xFFDBEAFE)),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'Profil Akun Saya',
                          style: TextStyle(
                            color: profilBiru,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _profil.namaLengkap,
                        style: const TextStyle(
                          color: profilGelap,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                        ),
                      ),
                      if (_email.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.mail_outline,
                              size: 12,
                              color: profilHint,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                _email,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: profilAbu,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TombolProfil(
                    label: 'Edit Profil',
                    ikon: Icons.edit_outlined,
                    tinggi: 30,
                    onPressed: dapatEdit ? () => _edit(tambahan) : null,
                  ),
                ),
                const SizedBox(width: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 78),
                  child: TombolProfil(
                    label: 'Logout',
                    warna: const Color(0xFFB50015),
                    latar: const Color(0xFFFFF6F7),
                    garis: const Color(0xFFFF3658),
                    tinggi: 30,
                    onPressed: _logout ? null : _keluar,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      );

  Widget _judul(
    IconData ikon,
    String judul,
    String deskripsi, {
    bool hijau = false,
  }) => Row(
    children: [
      Container(
        height: 24,
        width: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: hijau ? const Color(0xFFF0FDFA) : const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(
          ikon,
          color: hijau ? const Color(0xFF007B6E) : profilBiru,
          size: 14,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              judul,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: profilGelap,
              ),
            ),
            Text(
              deskripsi,
              style: const TextStyle(fontSize: 10, color: profilAbu),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _blok({
    required String label,
    required Widget child,
    Color warnaLabel = profilHint,
    Color warnaLatar = const Color(0xFFF8FAFC),
    Color garis = const Color(0xFFF1F5F9),
  }) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: warnaLatar,
      border: Border.all(color: garis),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: warnaLabel,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.45,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 2),
        child,
      ],
    ),
  );

  Widget _nilai(String nilai) => Text(
    nilai.isEmpty ? '-' : nilai,
    style: const TextStyle(
      color: Color(0xFF334155),
      fontSize: 12,
      fontWeight: FontWeight.w700,
      height: 1.3,
    ),
  );

  Widget _akademik(ProfilTambahan tambahan) {
    final studi = [
      if ((_profil.programStudi ?? '').isNotEmpty) _profil.programStudi!,
      if (_profil.semester != null) 'Semester ${_profil.semester}',
    ].join(' · ');
    return KartuProfil(
      child: Column(
        children: [
          _judul(
            Icons.school_outlined,
            'Informasi Akun & Skill',
            'Data akademik dan keahlian yang terdaftar',
          ),
          const SizedBox(height: 10),
          _blok(label: 'UNIVERSITAS', child: _nilai(tambahan.universitas)),
          const SizedBox(height: 8),
          _blok(label: 'PROGRAM STUDI & SEMESTER', child: _nilai(studi)),
          const SizedBox(height: 8),
          _blok(
            label: 'KEAHLIAN UTAMA',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (index, skill) in _profil.skills.indexed)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: index.isEven
                          ? const Color(0xFFEFF6FF)
                          : const Color(0xFFF0FDFA),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFCCFBF1)),
                    ),
                    child: Text(
                      skill,
                      style: const TextStyle(
                        color: Color(0xFF007B6E),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _status() {
    final aktif = _profil.tersedia;
    final warna = aktif ? profilHijau : profilAbu;
    final garis = aktif ? const Color(0xFFD1FAE5) : profilGaris;
    return _blok(
      label: 'STATUS PENCARIAN TIM',
      warnaLabel: aktif ? const Color(0xFF4D8F79) : profilAbu,
      warnaLatar: aktif ? const Color(0xFFF3FCF8) : const Color(0xFFF8FAFC),
      garis: garis,
      child: Row(
        children: [
          Icon(
            Icons.circle,
            size: 8,
            color: aktif ? const Color(0xFF10B981) : profilHint,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              aktif ? 'Aktif Mencari Projek' : 'Tidak Mencari Projek',
              style: TextStyle(
                color: warna,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: garis),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              aktif ? 'Tersedia' : 'Tidak tersedia',
              style: TextStyle(
                color: warna,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _badgePeran(
    IconData icon,
    String label,
    int jumlah,
    Color warna,
    Color latar,
  ) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: latar,
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: warna.withOpacity(0.16)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: warna),
        const SizedBox(width: 6),
        Text(
          '$label · $jumlah projek',
          style: TextStyle(
            color: warna,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );

  Widget _riwayat() => KartuProfil(
    child: Column(
      children: [
        _judul(
          Icons.work_outline,
          'Status & Riwayat Projek',
          'Ketersediaan pencarian tim dan proyek aktif',
          hijau: true,
        ),
        const SizedBox(height: 10),
        _status(),
        const SizedBox(height: 8),
        _blok(
          label: 'PERAN DI SKILLMATCH',
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (widget.jumlahProjek > 0)
                _badgePeran(
                  Icons.workspace_premium_outlined,
                  'Owner',
                  widget.jumlahProjek,
                  const Color(0xFF0F766E),
                  const Color(0xFFEFFCF8),
                ),
              if (widget.jumlahProjekDiikuti > 0)
                _badgePeran(
                  Icons.groups_outlined,
                  'Anggota',
                  widget.jumlahProjekDiikuti,
                  const Color(0xFF2563EB),
                  const Color(0xFFEFF6FF),
                ),
              if (widget.jumlahProjek == 0 && widget.jumlahProjekDiikuti == 0)
                const Text(
                  'Belum memiliki peran dalam projek.',
                  style: TextStyle(color: profilHint, fontSize: 11),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: widget.onOpenProjects,
          borderRadius: BorderRadius.circular(12),
          child: _blok(
            label: 'PROJEK SAYA',
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: profilGaris),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.folder_open_outlined,
                    size: 14,
                    color: profilHint,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.jumlahProjek > 0
                            ? '${widget.jumlahProjek} projek'
                            : 'Belum ada projek.',
                        style: const TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        widget.jumlahProjek > 0
                            ? 'Lihat projek yang Anda kelola.'
                            : 'Mulai cari rekan satu tim dan kerjakan ide seru bersama!',
                        style: const TextStyle(color: profilHint, fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: FutureBuilder<ProfilTambahan>(
      future: _tambahan,
      builder: (context, snapshot) {
        final tambahan = snapshot.data ?? const ProfilTambahan();
        return ListView(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
          children: [
            _identitas(tambahan, dapatEdit: snapshot.hasData && !_logout),
            if (snapshot.hasError)
              TextButton(
                onPressed: () => setState(
                  () => _tambahan = ProfilService().getProfilTambahan(),
                ),
                child: const Text('Muat ulang data profil'),
              ),
            const SizedBox(height: 12),
            _akademik(tambahan),
            const SizedBox(height: 12),
            _riwayat(),
          ],
        );
      },
    ),
  );
}
