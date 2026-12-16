import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/notifikasi_service.dart';
import '../widgets/ui.dart';
import 'permintaan_gabung_page.dart';

const _latarNotifikasi = Color(0xFFF8F9FF);
const _warnaJudul = Color(0xFF0B1C30);
const _warnaSekunder = Color(0xFF64748B);

class NotifikasiItem {
  const NotifikasiItem({
    required this.id,
    required this.nama,
    required this.pesan,
    required this.waktu,
    this.baru = true,
    this.fotoUrl,
    this.requestId,
    this.permintaan,
  });

  final String id;
  final String nama;
  final String pesan;
  final DateTime waktu;
  final bool baru;
  final String? fotoUrl;
  final String? requestId;
  final PermintaanGabung? permintaan;
}

class NotifikasiPage extends StatefulWidget {
  const NotifikasiPage({
    super.key,
    this.items = const [],
    this.onOpen,
    this.onDemo,
    this.demo = false,
  });

  final List<NotifikasiItem> items;
  final ValueChanged<NotifikasiItem>? onOpen;
  final VoidCallback? onDemo;
  final bool demo;

  @override
  State<NotifikasiPage> createState() => _NotifikasiPageState();
}

class _NotifikasiPageState extends State<NotifikasiPage> {
  final _sudahDibuka = <String>{};
  final _client = Supabase.instance.client;
  List<NotifikasiItem> _data = [];
  bool _memuat = true;
  bool _gagalMuat = false;
  bool _memproses = false;
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    if (!widget.demo && widget.items.isEmpty) {
      _muat();
      final userId = _client.auth.currentUser?.id;
      if (userId != null) {
        _channel = _client
            .channel('notifikasi-permintaan-$userId')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'project_join_requests',
              callback: (_) => _muat(),
            )
            .subscribe();
      }
    } else {
      _memuat = false;
    }
  }

  @override
  void dispose() {
    final channel = _channel;
    if (channel != null) unawaited(_client.removeChannel(channel).then<void>((_) {}));
    super.dispose();
  }

  bool _baru(NotifikasiItem item) =>
      item.baru && !_sudahDibuka.contains(item.id);

  Future<void> _muat() async {
    if (widget.demo || widget.items.isNotEmpty) return;
    if (mounted) setState(() { _memuat = true; _gagalMuat = false; });
    try {
      final daftar = await NotifikasiService().muatPermintaanMasuk();
      if (!mounted) return;
      setState(() {
        _data = daftar.map((request) => NotifikasiItem(
          id: request.id,
          nama: request.namaPemohon,
          pesan: 'Mengajukan bergabung ke proyek ${request.namaProjek}',
          waktu: request.waktu,
          fotoUrl: request.fotoUrl,
          requestId: request.id,
          permintaan: PermintaanGabung(
            nama: request.namaPemohon,
            namaProjek: request.namaProjek,
            fotoUrl: request.fotoUrl,
            universitas: request.universitas,
            programStudi: request.programStudi,
            semester: request.semester,
            skills: request.skills,
            tersedia: request.tersedia,
          ),
        )).toList();
        _memuat = false;
        _gagalMuat = false;
      });
    } catch (error) {
      debugPrint('Gagal memuat notifikasi SkillMatch: $error');
      if (!mounted) return;
      setState(() { _memuat = false; _gagalMuat = true; });
    }
  }

  Future<void> _buka(NotifikasiItem item) async {
    if (widget.onOpen != null) {
      setState(() => _sudahDibuka.add(item.id));
      widget.onOpen!(item);
      return;
    }
    final detail = item.permintaan;
    final requestId = item.requestId;
    if (detail == null || requestId == null || _memproses) return;

    setState(() => _sudahDibuka.add(item.id));
    final keputusan = await Navigator.of(context).push<KeputusanGabung>(
      MaterialPageRoute(
        builder: (_) => PermintaanGabungPage(permintaan: detail),
      ),
    );
    if (!mounted || keputusan == null) return;

    setState(() => _memproses = true);
    try {
      await NotifikasiService().tinjauPermintaan(
        requestId: requestId,
        terima: keputusan == KeputusanGabung.terima,
      );
      if (!mounted) return;
      pesan(
        context,
        keputusan == KeputusanGabung.terima
            ? 'Permintaan diterima. Anggota berhasil ditambahkan ke proyek.'
            : 'Permintaan bergabung ditolak.',
      );
      await _muat();
    } catch (error) {
      debugPrint('Gagal memproses permintaan bergabung: $error');
      if (mounted) pesan(context, 'Permintaan gagal diproses: $error');
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sumber = widget.demo || widget.items.isNotEmpty ? widget.items : _data;
    final items = [...sumber]..sort((a, b) => b.waktu.compareTo(a.waktu));
    final terdapatBaru = items.any(_baru);

    return Scaffold(
      backgroundColor: _latarNotifikasi,
      appBar: AppBar(
        backgroundColor: _latarNotifikasi,
        foregroundColor: _warnaJudul,
        toolbarHeight: 80,
        leadingWidth: 72,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: Text(
          'Notifikasi',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: _warnaJudul,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: ListView(
              padding: const EdgeInsets.only(top: 12, bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.only(
                    left: 10,
                    right: 10,
                    bottom: 18,
                  ),
                  child: Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        terdapatBaru ? 'Notifikasi baru' : 'Notifikasi terbaru',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          height: 16 / 12,
                          letterSpacing: .24,
                          fontWeight: FontWeight.w600,
                          color: _warnaJudul,
                        ),
                      ),
                      if (widget.demo)
                        const Text(
                          '· Demo',
                          style: TextStyle(fontSize: 11, color: _warnaSekunder),
                        ),
                    ],
                  ),
                ),
                if (_memuat)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                if (_gagalMuat)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: TextButton.icon(
                        onPressed: _muat,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Gagal memuat notifikasi. Coba lagi.'),
                      ),
                    ),
                  ),
                if (!_memuat && !_gagalMuat && items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.notifications_none_rounded,
                          size: 36,
                          color: _warnaSekunder,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Belum ada notifikasi',
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w600,
                            color: _warnaJudul,
                          ),
                        ),
                        if (widget.onDemo != null)
                          TextButton(
                            onPressed: widget.onDemo,
                            child: const Text(
                              'Lihat contoh permintaan bergabung',
                            ),
                          ),
                      ],
                    ),
                  ),
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 23, 26),
                    child: _KartuNotifikasi(
                      item: item,
                      baru: _baru(item),
                      onTap: (widget.onOpen == null && item.permintaan == null)
                          ? null
                          : () => _buka(item),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KartuNotifikasi extends StatelessWidget {
  const _KartuNotifikasi({required this.item, required this.baru, this.onTap});

  final NotifikasiItem item;
  final bool baru;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(15);
    final fotoUrl = item.fotoUrl;
    final avatar = CircleAvatar(
      radius: 20,
      backgroundColor: const Color(0xFFE5EEFF),
      foregroundColor: const Color(0xFF004AC6),
      child: Text(
        item.nama.trim().isEmpty ? '?' : item.nama.trim().characters.first,
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: _warnaSekunder,
        borderRadius: borderRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: borderRadius,
            side: const BorderSide(color: _warnaSekunder),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 90),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 12, 8),
                    child: Row(
                      children: [
                        if (fotoUrl == null || fotoUrl.isEmpty)
                          avatar
                        else
                          ClipOval(
                            child: Image.network(
                              fotoUrl,
                              width: 40,
                              height: 40,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stack) => avatar,
                            ),
                          ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: EdgeInsets.only(right: baru ? 48 : 0),
                                child: Text(
                                  item.nama,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    height: 16 / 12,
                                    letterSpacing: .24,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                item.pesan,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10,
                                  height: 1.6,
                                  letterSpacing: .24,
                                  fontWeight: FontWeight.w600,
                                  color: _warnaSekunder,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _waktuRelatif(item.waktu),
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 8,
                                  height: 2,
                                  letterSpacing: .24,
                                  fontWeight: FontWeight.w600,
                                  color: _warnaSekunder,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (baru)
                  Positioned(
                    top: 7,
                    right: 10,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5EEFF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        child: Text(
                          'Baru',
                          style: GoogleFonts.plusJakartaSans(
                            color: const Color(0xFF004AC6),
                            fontSize: 11,
                            height: 14 / 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .33,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _waktuRelatif(DateTime waktu) {
  final selisih = DateTime.now().difference(waktu);
  if (selisih.inMinutes < 1) return 'Baru saja';
  if (selisih.inHours < 1) return '${selisih.inMinutes} menit yang lalu';
  if (selisih.inDays < 1) return '${selisih.inHours} jam yang lalu';
  return '${selisih.inDays} hari yang lalu';
}
