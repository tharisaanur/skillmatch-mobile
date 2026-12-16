import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/projek.dart';
import '../services/projek_service.dart';
import '../widgets/ui.dart';
import 'filter_projek.dart';
import 'detail_projek_page.dart';

class JelajahiPage extends StatefulWidget {
  final List<String> skills;
  final String userId;

  const JelajahiPage({
    super.key,
    required this.skills,
    required this.userId,
  });

  @override
  State<JelajahiPage> createState() => _JelajahiPageState();
}

class _JelajahiPageState extends State<JelajahiPage> {
  static final _gayaTombolProjek = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(0, 46)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    ),
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );

  String query = '';
  int deadline = 0;
  bool _memuat = true;
  bool _gagal = false;
  List<Projek> _projek = [];
  Set<String> _anggota = {};
  Set<String> _menunggu = {};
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
    _channel = Supabase.instance.client
        .channel('jelajahi-proyek-${widget.userId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'projects',
          callback: (_) => _muat(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'project_join_requests',
          callback: (_) => _muat(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'project_members',
          callback: (_) => _muat(),
        )
        .subscribe();
  }

  @override
  void didUpdateWidget(covariant JelajahiPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      final channel = _channel;
      if (channel != null) unawaited(Supabase.instance.client.removeChannel(channel).then<void>((_) {}));
      _channel = null;
      _dengarkanPerubahan();
      _muat();
    }
  }

  Future<void> _muat() async {
    if (!mounted) return;
    setState(() { _memuat = true; _gagal = false; });
    try {
      final service = ProjekService();
      final projek = await service.muatProjekJelajahi();
      final status = await service.muatStatusProjekPengguna();
      if (!mounted) return;
      setState(() {
        _projek = projek;
        _anggota = status.anggota;
        _menunggu = status.menunggu;
        _memuat = false;
        _gagal = false;
      });
    } catch (error) {
      debugPrint('Gagal memuat jelajah proyek: $error');
      if (!mounted) return;
      setState(() { _memuat = false; _gagal = true; });
    }
  }

  Future<bool> _ajukan(Projek projek) async {
    final id = projek.id;
    if (id == null) {
      pesan(context, 'Identitas proyek tidak ditemukan. Muat ulang halaman.');
      return false;
    }
    try {
      await ProjekService().ajukanGabung(id);
      if (!mounted) return false;
      setState(() => _menunggu.add(id));
      pesan(context, 'Pengajuan berhasil dikirim. Tunggu persetujuan pemilik proyek.');
      return true;
    } catch (error) {
      debugPrint('Pengajuan bergabung gagal: $error');
      if (mounted) pesan(context, _pesanError(error));
      return false;
    }
  }

  String _pesanError(Object error) {
    final pesanError = error.toString().toLowerCase();
    if (pesanError.contains('kapasitas') || pesanError.contains('penuh')) {
      return 'Kapasitas anggota proyek sudah penuh.';
    }
    if (pesanError.contains('sudah menjadi anggota')) {
      return 'Kamu sudah menjadi anggota proyek ini.';
    }
    if (pesanError.contains('pemilik')) {
      return 'Kamu adalah pemilik proyek ini.';
    }
    return 'Pengajuan belum berhasil dikirim. Periksa koneksi lalu coba lagi.';
  }

  String _statusTombol(Projek projek) {
    final id = projek.id;
    if (projek.ownerId == widget.userId) return 'Proyek Milikmu';
    if (id != null && _anggota.contains(id)) return 'Sudah Bergabung';
    if (id != null && _menunggu.contains(id)) return 'Menunggu Persetujuan';
    return 'Ajukan Gabung';
  }

  bool _dapatMengajukan(Projek projek) {
    final id = projek.id;
    return id != null &&
        projek.ownerId != widget.userId &&
        !_anggota.contains(id) &&
        !_menunggu.contains(id) &&
        projek.anggota < projek.kapasitas;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final hasil = _projek.where((p) {
      final cocokQuery = '${p.nama} ${p.deskripsi} ${p.skills.join(' ')} ${p.roles.join(' ')}'
          .toLowerCase()
          .contains(query.toLowerCase());
      final cocokDeadline = deadline == 0 ||
          (!p.deadline.isBefore(today) &&
              !p.deadline.isAfter(today.add(Duration(days: deadline))));
      return cocokQuery && cocokDeadline;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        const Text(
          'Temukan projekmu',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const Text(
          'Pilih ide yang ingin kamu wujudkan.',
          style: TextStyle(color: abu),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                onChanged: (v) => setState(() => query = v),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Cari projek atau keahlian',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              onPressed: () async {
                final v = await bukaFilter(context, deadline);
                if (mounted && v != null) setState(() => deadline = v);
              },
              icon: const Icon(Icons.tune),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Rekomendasi Projek',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        if (_memuat)
          const Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_gagal)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: TextButton.icon(
                onPressed: _muat,
                icon: const Icon(Icons.refresh),
                label: const Text('Gagal memuat proyek. Coba lagi.'),
              ),
            ),
          )
        else if (hasil.isEmpty)
          const Padding(
            padding: EdgeInsets.all(22),
            child: Center(child: Text('Belum ada proyek yang tersedia atau sesuai pencarian.')),
          ),
        for (final p in hasil)
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.nama,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Oleh ${p.pemilik}',
                    style: const TextStyle(color: abu, fontSize: 11),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    p.deskripsi,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: abu, fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 2,
                    children: [
                      ...p.skills.map((s) => Chip(label: Text(s))),
                      Chip(
                        backgroundColor: const Color(0xFFD6F5ED),
                        label: Text('${p.cocok(widget.skills)}% Cocok'),
                      ),
                    ],
                  ),
                  Text(
                    '${p.anggota}/${p.kapasitas} anggota   ·   ${p.tanggal}',
                    style: const TextStyle(color: abu),
                  ),
                  const SizedBox(height: 12),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: _gayaTombolProjek,
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => DetailProjekPage(
                                  projek: p,
                                  skills: widget.skills,
                                  statusGabung: _statusTombol(p),
                                  onGabung: _dapatMengajukan(p)
                                      ? () => _ajukan(p)
                                      : null,
                                ),
                              ),
                            ),
                            child: const Text('Lihat Detail', textAlign: TextAlign.center),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ElevatedButton(
                            style: _gayaTombolProjek,
                            onPressed: _dapatMengajukan(p) ? () => _ajukan(p) : null,
                            child: Text(
                              _statusTombol(p),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
