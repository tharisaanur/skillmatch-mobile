import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/projek.dart';
import '../services/projek_service.dart';
import '../widgets/projek_ui.dart';
import '../widgets/ui.dart';
import 'buat_projek_page.dart';
import 'kelola_projek_page.dart';

class ProjekSayaPage extends StatefulWidget {
  const ProjekSayaPage({
    super.key,
    required this.skills,
    this.userId,
    this.namaPemilik = 'Saya',
    this.onCreatedCountChanged,
  });

  final List<String> skills;
  final String? userId;
  final String namaPemilik;
  final ValueChanged<int>? onCreatedCountChanged;

  @override
  State<ProjekSayaPage> createState() => _ProjekSayaPageState();
}

class _ProjekSayaPageState extends State<ProjekSayaPage> {
  int _tab = 0;
  bool _memuat = true;
  bool _gagalMuat = false;
  List<Projek> _dibuat = [];
  List<Projek> _diikuti = [];
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    _muat();
    _dengarkanPerubahan();
  }

  @override
  void dispose() {
    final channel = _channel;
    if (channel != null) unawaited(Supabase.instance.client.removeChannel(channel).then<void>((_) {}));
    super.dispose();
  }

  void _dengarkanPerubahan() {
    final userId = widget.userId;
    if (userId == null) return;
    _channel = Supabase.instance.client
        .channel('projek-saya-$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'project_members',
          callback: (_) => _muat(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'projects',
          callback: (_) => _muat(),
        )
        .subscribe();
  }

  @override
  void didUpdateWidget(covariant ProjekSayaPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      final channel = _channel;
      if (channel != null) unawaited(Supabase.instance.client.removeChannel(channel).then<void>((_) {}));
      _channel = null;
      _dengarkanPerubahan();
      _dibuat = [];
      _diikuti = [];
      _memuat = true;
      _gagalMuat = false;
      _muat();
    }
  }

  Future<void> _muat() async {
    final userId = widget.userId;
    if (mounted) setState(() => _memuat = true);
    try {
      final hasil = userId == null
          ? <List<Projek>>[<Projek>[], <Projek>[]]
          : await Future.wait([
              ProjekService().muatProjekDibuat(userId),
              ProjekService().muatProjekDiikuti(userId),
            ]);
      if (!mounted || userId != widget.userId) return;
      setState(() {
        _dibuat = hasil[0];
        _diikuti = hasil[1];
        _memuat = false;
        _gagalMuat = false;
      });
      widget.onCreatedCountChanged?.call(hasil[0].length);
    } catch (_) {
      if (!mounted || userId != widget.userId) return;
      setState(() {
        _memuat = false;
        _gagalMuat = true;
      });
    }
  }

  Future<void> _buatProjek() async {
    final userId = widget.userId;
    final dibuat = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => BuatProjekPage(
          namaPemilik: widget.namaPemilik,
          pilihanKeahlian: widget.skills,
          onSave: (projek) async {
            if (userId == null || userId != widget.userId) {
              throw StateError('Sesi pengguna berubah. Silakan coba lagi.');
            }
            await ProjekService().buatProjek(projek);
          },
        ),
      ),
    );
    if (mounted && dibuat == true) {
      setState(() => _tab = 0);
      await _muat();
      if (mounted) pesan(context, 'Projek berhasil dipublikasikan.');
    }
  }

  Widget _tabPilihan(int indeks, IconData ikon, String label) {
    final aktif = _tab == indeks;
    final warna = aktif ? Colors.white : const Color(0xFF334155);
    final radius = BorderRadius.circular(12);
    return Expanded(
      child: Semantics(
        button: true,
        selected: aktif,
        child: Material(
          color: aktif ? projekBiru : Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: () {
              setState(() => _tab = indeks);
              if (indeks == 1) _muat();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 38),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(ikon, size: 17, color: warna),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: teksProjek(
                          12,
                          warna: warna,
                          bobot: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _lencana(String label, Color warna, {IconData? ikon}) => DecoratedBox(
    decoration: BoxDecoration(
      color: warna,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ikon != null) ...[
            Icon(ikon, size: 7, color: Colors.white),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              style: teksProjek(
                11,
                warna: Colors.white,
                bobot: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _kartu(
    Projek projek, {
    required bool pemilik,
    bool demo = false,
  }) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Colors.white, Color(0xFFF2F4FE)],
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        stops: [.38, 1],
      ),
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1F111827),
          blurRadius: 5,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _lencana('Projek Sedang Berjalan', projekHijau, ikon: Icons.circle),
        const SizedBox(height: 12),
        _lencana(
          pemilik ? 'Pemilik Projek' : 'Tergabung dalam Projek',
          projekBiru,
        ),
        const SizedBox(height: 8),
        Text(projek.nama, style: teksProjek(20, bobot: FontWeight.w800)),
        if (!demo && projek.roles.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'Role: ${projek.roles.join(', ')}',
            style: teksProjek(12, warna: projekAbu),
          ),
        ],
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
          decoration: BoxDecoration(
            color: const Color(0xFFEDF2FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text(
                    pemilik
                        ? 'Anggota Tim: ${projek.anggota}/${projek.kapasitas}'
                        : 'Pemilik: ${projek.pemilik}',
                    style: teksProjek(12, bobot: FontWeight.w600),
                  ),
                  Text(
                    'Tenggat: ${projek.tenggat(singkat: !pemilik)}',
                    style: teksProjek(
                      13,
                      bobot: FontWeight.w700,
                      warna: projekBiru,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              ElevatedButton(
                style: tombolProjek(38, radius: 12),
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        KelolaProjekPage(projek: projek, pemilik: pemilik),
                  ),
                ),
                child: Text(pemilik ? 'Kelola Projek' : 'Buka Halaman Projek'),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: projekLatar,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 18, 24),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Projek Saya',
                style: teksProjek(26, bobot: FontWeight.w800),
              ),
              const SizedBox(height: 28),
              Text(
                'Buat ide yang ingin kamu wujudkan.',
                style: teksProjek(14, warna: projekAbu),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                style: tombolProjek(40, radius: 12),
                onPressed: _memuat || _gagalMuat ? null : _buatProjek,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Buat Projek'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 48),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFE4EBFB),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              _tabPilihan(
                0,
                Icons.rocket_launch_outlined,
                'Projek Dibuat (${_dibuat.length})',
              ),
              _tabPilihan(1, Icons.group_work_outlined, 'Projek Diikuti'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_memuat)
          const Center(child: CircularProgressIndicator())
        else if (_gagalMuat)
          TextButton(
            onPressed: () {
              setState(() {
                _memuat = true;
                _gagalMuat = false;
              });
              _muat();
            },
            child: const Text('Gagal memuat. Coba lagi.'),
          )
        else if (_tab == 0 && _dibuat.isNotEmpty)
          for (final projek in _dibuat) _kartu(projek, pemilik: true)
        else if (_tab == 1 && _diikuti.isNotEmpty)
          for (final projek in _diikuti) _kartu(projek, pemilik: false)
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 28),
            child: Column(
              children: [
                Icon(
                  _tab == 0 ? Icons.work_outline : Icons.groups_outlined,
                  size: 34,
                  color: projekAbu,
                ),
                const SizedBox(height: 10),
                Text(
                  _tab == 0 ? 'Belum ada proyek yang kamu buat.' : 'Belum ada proyek yang kamu ikuti.',
                  textAlign: TextAlign.center,
                  style: teksProjek(13, warna: projekAbu),
                ),
                if (_tab == 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Buat proyek pertama untuk mulai mencari anggota tim.',
                    textAlign: TextAlign.center,
                    style: teksProjek(11, warna: projekAbu),
                  ),
                ],
              ],
            ),
          ),
      ],
    ),
  );
}
