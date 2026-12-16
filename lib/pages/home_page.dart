import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/profil.dart';
import '../services/auth_service.dart';
import '../services/profil_service.dart';
import '../services/projek_service.dart';
import '../services/notifikasi_service.dart';
import '../widgets/ui.dart';
import 'jelajahi_page.dart';
import 'notifikasi_page.dart';
import 'notifikasi_demo_page.dart';
import 'profil_page.dart';
import 'projek_saya_page.dart';

class HomePage extends StatefulWidget {
  final Profil profil;
  final ValueChanged<Profil> onProfileUpdated;
  const HomePage({
    super.key,
    required this.profil,
    required this.onProfileUpdated,
  });
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Profil _profil;
  int tab = 0;
  int jumlahProjek = 0;
  int _jumlahProjekDiikuti = 0;
  int _jumlahPengguna = 0;
  int _jumlahProgramStudi = 0;
  int _jumlahProjekPlatform = 0;
  int _jumlahNotifikasi = 0;
  bool _memuatStatistik = true;
  bool busy = false;
  RealtimeChannel? _dashboardChannel;
  String? fotoProfilUrl;
  Profil get profil => _profil;
 void _perbaruiProfil(Profil profilBaru) {
    if (!mounted) return;

    setState(() {
      _profil = profilBaru;
    });

    widget.onProfileUpdated(profilBaru);
  }

  @override
  void initState() {
    super.initState();
    _profil = widget.profil;

    _muatFotoProfil();
    _muatPeranProjek();
    _muatDashboard();
    _dengarkanPerubahanDashboard();
  }

  @override
  void dispose() {
    final channel = _dashboardChannel;
    if (channel != null) {
      unawaited(Supabase.instance.client.removeChannel(channel).then<void>((_) {}));
    }
    super.dispose();
  }

  Future<void> _muatPeranProjek() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      final service = ProjekService();
      final hasil = await Future.wait([
        service.muatProjekDibuat(userId),
        service.muatProjekDiikuti(userId),
      ]);
      if (!mounted) return;
      setState(() {
        jumlahProjek = hasil[0].length;
        _jumlahProjekDiikuti = hasil[1].length;
      });
    } catch (error) {
      debugPrint('Gagal memuat peran projek pengguna: $error');
    }
  }

  Future<void> _muatDashboard() async {
    try {
      final statistik = await ProjekService().muatStatistik();
      if (!mounted) return;
      setState(() {
        _jumlahPengguna = statistik.jumlahPengguna;
        _jumlahProgramStudi = statistik.jumlahProgramStudi;
        _jumlahProjekPlatform = statistik.jumlahProjek;
        _memuatStatistik = false;
      });
    } catch (error) {
      debugPrint('Gagal memuat statistik SkillMatch: $error');
      if (mounted) setState(() => _memuatStatistik = false);
    }

    try {
      final notifikasi = await NotifikasiService().muatPermintaanMasuk();
      if (!mounted) return;
      setState(() => _jumlahNotifikasi = notifikasi.length);
    } catch (error) {
      debugPrint('Gagal memuat jumlah notifikasi SkillMatch: $error');
    }
  }

  void _dengarkanPerubahanDashboard() {
    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;
    if (userId == null) return;

    _dashboardChannel = client
        .channel('dashboard-skillmatch-$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'projects',
          callback: (_) {
            _muatDashboard();
            _muatPeranProjek();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'profiles',
          callback: (_) => _muatDashboard(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'project_members',
          callback: (_) => _muatPeranProjek(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'project_join_requests',
          callback: (_) => _muatDashboard(),
        )
        .subscribe();
  }

  Widget _ikonNotifikasi({Color color = const Color(0xFF475569), double size = 22}) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
      Icon(
        Icons.notifications_none,
        color: color,
        size: size,
      ),
      if (_jumlahNotifikasi > 0)
        Positioned(
          right: -3, // sebelumnya -7
          top: -6,
          child: Container(
            constraints: const BoxConstraints(
              minWidth: 16,
              minHeight: 16,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: 4,
              vertical: 1,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFDC3545),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white,
                width: 1.2,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              _jumlahNotifikasi > 99 ? '99+' : '$_jumlahNotifikasi',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

@override
void didUpdateWidget(covariant HomePage oldWidget) {
  super.didUpdateWidget(oldWidget);

  if (oldWidget.profil != widget.profil) {
    _profil = widget.profil;
  }

  if (oldWidget.profil.id != widget.profil.id) {
    fotoProfilUrl = null;
    _muatFotoProfil();
  }
}

  Future<void> _muatFotoProfil() async {
    try {
      final tambahan = await ProfilService().getProfilTambahan();
      if (!mounted) return;
      setState(() => fotoProfilUrl = tambahan.fotoUrl);
    } catch (error) {
      // Beranda tetap dapat digunakan meskipun foto gagal dimuat.
      debugPrint('Gagal memuat foto profil di beranda: $error');
    }
  }

  Widget _avatarBeranda() {
    final url = fotoProfilUrl;
    if (url == null || url.isEmpty) {
      return const CircleAvatar(
        backgroundColor: Color(0xFFE5EEFF),
        child: Icon(Icons.person, color: biru),
      );
    }

    return CircleAvatar(
      backgroundColor: const Color(0xFFE5EEFF),
      child: ClipOval(
        child: Image.network(
          url,
          key: ValueKey(url),
          width: 40,
          height: 40,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, progress) => progress == null
              ? child
              : const Icon(Icons.person, color: biru),
          errorBuilder: (context, error, stackTrace) =>
              const Icon(Icons.person, color: biru),
        ),
      ),
    );
  }
  void belum() =>
      pesan(context, 'Fitur ini belum tersedia pada tahap pertama.');
  Future<void> logout() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await AuthService().logout();
    } catch (_) {
      if (mounted) pesan(context, 'Gagal keluar. Coba lagi.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> bukaNotifikasi() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => NotifikasiPage(
          onDemo: () => Navigator.push<void>(
            context,
            MaterialPageRoute(builder: (_) => const NotifikasiDemoPage()),
          ),
        ),
      ),
    );
    if (mounted) _muatDashboard();
  }

  Widget kotak({
    required Widget child,
    Color color = Colors.white,
    EdgeInsets padding = const EdgeInsets.all(18),
  }) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(18),
    ),
    child: child,
  );
  Widget judul(String s) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 10),
    child: Text(
      s,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: gelap,
      ),
    ),
  );
  Widget statistik(
    String label,
    String jumlah,
    IconData icon,
    Color color,
    Color bg,
    String note,
  ) => kotak(
    color: bg,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    jumlah,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: gelap,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            note,
            style: const TextStyle(
              fontSize: 10,
              color: hijau,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
  Widget aksi(IconData icon, String label, VoidCallback action) => Expanded(
    child: InkWell(
      onTap: action,
      borderRadius: BorderRadius.circular(12),
      child: kotak(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        child: Column(
          children: [
            Icon(icon, color: biru, size: 24),
            const SizedBox(height: 5),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    ),
  );
  Widget beranda() => ListView(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
    children: [
      kotak(
        child: Row(
          children: [
            _avatarBeranda(),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Halo, ${profil.namaLengkap.split(' ').first}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    [
                      profil.programStudi ?? 'Program studi belum diisi',
                      if (profil.semester != null) 'Smt ${profil.semester}',
                    ].join(' • '),
                    style: const TextStyle(fontSize: 11, color: abu),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  profil.tersedia ? '• Tersedia untuk Tim' : '• Tidak tersedia',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: biru, fontSize: 10),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [Color(0xFFE9EEFF), Color(0xFFBCD7FF), Color(0xFFD5F4EC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'SkillMatch',
                      style: TextStyle(
                        color: biru,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  const Text(
                    'Temukan Tim,\nKembangkan Ide,',
                    style: TextStyle(
                      fontSize: 20,
                      height: 1.12,
                      fontWeight: FontWeight.bold,
                      color: gelap,
                    ),
                  ),
                  const Text(
                    'Wujudkan Projek',
                    style: TextStyle(
                      fontSize: 20,
                      height: 1.12,
                      fontWeight: FontWeight.bold,
                      color: biru,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Kolaborasi dengan talenta lintas bidang untuk wujudkan ide.',
                    style: TextStyle(color: abu, fontSize: 11),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () => setState(() => tab = 1),
                    icon: const Icon(Icons.groups_outlined, size: 18),
                    label: const Text(
                      'Temukan Tim Projek',
                      style: TextStyle(fontSize: 11),
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      minimumSize: const Size(0, 38),
                    ),
                  ),
                ],
              ),
            ),
            const Expanded(
              flex: 2,
              child: Icon(
                Icons.groups_rounded,
                color: Color(0xFF3F91F9),
                size: 76,
              ),
            ),
          ],
        ),
      ),
      judul('Statistik SkillMatch'),
      Text(
        _memuatStatistik ? 'Memuat data dari Supabase…' : 'Data langsung dari Supabase',
        style: const TextStyle(color: abu, fontSize: 10),
      ),
      const SizedBox(height: 5),
      statistik(
        'Total Pengguna',
        _memuatStatistik ? '…' : '$_jumlahPengguna',
        Icons.groups_outlined,
        const Color(0xFF0876F9),
        const Color(0xFFE2F1FF),
        'Pengguna terdaftar',
      ),
      const SizedBox(height: 10),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: statistik(
              'Program Studi',
              _memuatStatistik ? '…' : '$_jumlahProgramStudi',
              Icons.school_outlined,
              const Color(0xFF24B99C),
              const Color(0xFFD6F5ED),
              'Program studi terdaftar',
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: statistik(
              'Projek Terbentuk',
              _memuatStatistik ? '…' : '$_jumlahProjekPlatform',
              Icons.work_outline,
              const Color(0xFF8861F9),
              const Color(0xFFE8E1FF),
              'Proyek tersimpan',
            ),
          ),
        ],
      ),
      judul('Mulai di SkillMatch'),
      Row(
        children: [
          aksi(
            Icons.people_outline,
            'Temukan Rekan',
            () => setState(() => tab = 1),
          ),
          const SizedBox(width: 8),
          aksi(Icons.auto_awesome_outlined, 'Kolaborasi', belum),
          const SizedBox(width: 8),
          aksi(
            Icons.lightbulb_outline,
            'Wujudkan Ide',
            () => setState(() => tab = 2),
          ),
        ],
      ),
    ],
  );
  AppBar _header() {
    final diProfil = tab == 3;
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      toolbarHeight: diProfil ? 62 : kToolbarHeight,
      titleSpacing: 16,
      shape: diProfil
          ? const Border(bottom: BorderSide(color: Color(0xFFF1F5F9)))
          : null,
      title: Row(
        children: [
          Image.asset(
            'assets/images/logo.png',
            width: diProfil ? 42 : 40,
            height: diProfil ? 42 : 40,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 8),
          if (diProfil)
            const Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SKILLMATCH',
                    style: TextStyle(
                      color: Color(0xFF111827),
                      fontSize: 14,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.35,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Profil Mahasiswa',
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 10,
                      height: 1.5,
                      letterSpacing: .25,
                    ),
                  ),
                ],
              ),
            )
          else
            const Text(
              'SkillMatch',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
        ],
      ),
      actions: [
        if (diProfil)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              onPressed: bukaNotifikasi,
              tooltip: 'Notifikasi',
              icon: Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: _ikonNotifikasi(size: 16),
              ),
              padding: const EdgeInsets.all(8),
            ),
          )
        else
          IconButton(
            onPressed: bukaNotifikasi,
            tooltip: 'Notifikasi',
            icon: _ikonNotifikasi(),
          ),
      ],
    );
  }

  Widget _navigation() {
    const destinations = [
      (Icons.home_outlined, 'Beranda'),
      (Icons.explore_outlined, 'Jelajahi'),
      (Icons.work_outline_rounded, 'Projek Saya'),
      (Icons.person_outline_rounded, 'Profil'),
    ];
    return Material(
      color: const Color(0xFFFBFBFB),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 7, 16, 7),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: Row(
              children: [
                for (final (index, destination) in destinations.indexed)
                  Expanded(
                    child: _destination(index, destination.$1, destination.$2),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _destination(int index, IconData icon, String label) {
    final active = index == tab;
    final color = active
        ? (index == 2 ? const Color(0xFF004AC6) : const Color(0xFF4F46E5))
        : const Color(0xFF64748B);
    final radius = BorderRadius.circular(12);
    return Semantics(
      selected: active,
      button: true,
      child: Ink(
        decoration: BoxDecoration(
          color: active ? const Color(0xFFEEF2FF) : null,
          borderRadius: radius,
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: () {
            setState(() => tab = index);
            // Muat ulang saat kembali ke Beranda agar foto terbaru dari
            // halaman Profil langsung ikut ditampilkan.
            if (index == 0) _muatFotoProfil();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: color, size: 24),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      color: color,
                      fontSize: 10,
                      height: 1.6,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: tab == 3 ? Colors.white : null,
    appBar: (tab == 0 || tab == 3) ? _header() : null,

    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: IndexedStack(
            index: tab,
            children: [
              beranda(),

              JelajahiPage(skills: profil.skills, userId: profil.id),

              ProjekSayaPage(
                skills: profil.skills,
                userId: profil.id,
                namaPemilik: profil.namaLengkap,
                onCreatedCountChanged: (jumlah) {
                  if (mounted && jumlahProjek != jumlah) {
                    setState(() => jumlahProjek = jumlah);
                  }
                },
              ),

          ProfilPage(
            profil: profil,
            onUpdated: _perbaruiProfil,
            onLogout: logout,
            onOpenProjects: () => setState(() => tab = 2),
            jumlahProjek: jumlahProjek,
            jumlahProjekDiikuti: _jumlahProjekDiikuti,
          ),
            ],
          ),
        ),
      ),
    ),

    bottomNavigationBar: _navigation(),
  );
}
