import 'package:flutter/material.dart';

import '../widgets/ui.dart';
import 'notifikasi_page.dart';
import 'permintaan_gabung_page.dart';

class NotifikasiDemoPage extends StatefulWidget {
  const NotifikasiDemoPage({super.key});

  @override
  State<NotifikasiDemoPage> createState() => _NotifikasiDemoPageState();
}

class _NotifikasiDemoPageState extends State<NotifikasiDemoPage> {
  static const _permintaan = {
    'ninda': PermintaanGabung(
      nama: 'Ninda Pramudita',
      kecocokan: 75,
      programStudi: 'Teknik Informatika',
      skills: ['UI/UX', 'Figma', 'Flutter'],
      tersedia: true,
    ),
    'tharisah': PermintaanGabung(
      nama: 'Tharisah Nur Fadhilah',
      email: 'tharisah@example.test',
      kecocokan: 95,
      universitas: 'Universitas Pancasila',
      programStudi: 'Teknik Informatika',
      semester: 6,
      skills: ['React JS', 'Tailwind CSS', 'Rest API', 'Node.js'],
      tersedia: true,
      riwayat: [
        RiwayatProjekGabung(
          nama: 'AI Deteksi Sampah',
          deskripsi:
              'Membangun model AI untuk mengenali jenis sampah melalui kamera.',
          pemilik: true,
        ),
        RiwayatProjekGabung(
          nama: 'Sistem Absensi Mahasiswa',
          deskripsi: 'Aplikasi absensi berbasis QR Code.',
        ),
      ],
    ),
  };

  final _sekarang = DateTime.now();
  final _keputusan = <String, KeputusanGabung>{};

  Future<void> _buka(NotifikasiItem item) async {
    final permintaan = _permintaan[item.id];
    if (permintaan == null) {
      pesan(context, item.pesan);
      return;
    }
    if (_keputusan.containsKey(item.id)) {
      pesan(context, 'Permintaan demo ini sudah ditinjau.');
      return;
    }
    final keputusan = await Navigator.of(context).push<KeputusanGabung>(
      MaterialPageRoute(
        builder: (_) => PermintaanGabungPage(permintaan: permintaan),
      ),
    );
    if (!mounted || keputusan == null) return;
    setState(() => _keputusan[item.id] = keputusan);
    pesan(context, _pesanKeputusan(keputusan));
  }

  String _pesanKeputusan(KeputusanGabung? keputusan) => switch (keputusan) {
    KeputusanGabung.terima => 'Permintaan gabung diterima',
    KeputusanGabung.tolak => 'Permintaan gabung ditolak',
    null => 'Ingin bergabung dalam tim',
  };

  @override
  Widget build(BuildContext context) => NotifikasiPage(
    demo: true,
    onOpen: _buka,
    items: [
      NotifikasiItem(
        id: 'diterima',
        nama: 'Jesen Saputra',
        pesan: 'Menerima kamu dalam projek',
        waktu: _sekarang.subtract(const Duration(minutes: 1)),
      ),
      for (final entry in _permintaan.entries)
        NotifikasiItem(
          id: entry.key,
          nama: entry.value.nama,
          pesan: _pesanKeputusan(_keputusan[entry.key]),
          waktu: _sekarang.subtract(const Duration(minutes: 2)),
          baru: !_keputusan.containsKey(entry.key),
        ),
    ],
  );
}
