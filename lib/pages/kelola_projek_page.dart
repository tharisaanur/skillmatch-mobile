import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/projek.dart';
import '../services/projek_service.dart';
import '../widgets/ui.dart';

// Data lokal untuk demo. Belum terhubung dengan Supabase.
class _PesanTim {
  final String teks, waktu, pengirim;
  final bool sendiri;
  const _PesanTim(this.teks, this.waktu, this.pengirim, this.sendiri);
}

class _Lampiran {
  final String nama, ukuran, keterangan;
  final Uint8List? bytes;
  const _Lampiran(this.nama, this.ukuran, this.keterangan, [this.bytes]);
}

class KelolaProjekPage extends StatefulWidget {
  final Projek projek;
  final bool pemilik;
  const KelolaProjekPage({
    super.key,
    required this.projek,
    this.pemilik = true,
  });

  @override
  State<KelolaProjekPage> createState() => _KelolaProjekPageState();
}

class _KelolaProjekPageState extends State<KelolaProjekPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  int _tab = 1; // Lampiran = 0, Obrolan = 1.
  bool _memilih = false;
  late final List<_PesanTim> _pesan;
  late final List<_Lampiran> _dokumen;
  List<AnggotaProyek> _anggotaTim = [];
  bool _memuatAnggotaTim = false;
  RealtimeChannel? _anggotaChannel;

  static const _panel = Color(0xFFEDF3FF);
  static const _teal = Color(0xFF36999B);
  static const _maxBytes = 25 * 1000 * 1000;

  @override
void initState() {
  super.initState();

  // Inisialisasi daftar pesan dan lampiran
  _pesan = [];
  _dokumen = [];

  // Ambil dokumen yang dibawa dari data proyek
  final dokumen = widget.projek.dokumen;

  if (dokumen != null) {
    _dokumen.add(
      _Lampiran(
        dokumen.nama,
        dokumen.ukuran >= 1000000
            ? '${(dokumen.ukuran / 1000000).toStringAsFixed(1)} MB'
            : '${(dokumen.ukuran / 1000).toStringAsFixed(1)} KB',
        dokumen.bytes == null
            ? 'Lampiran dipilih di sesi sebelumnya'
            : 'Ditambahkan saat membuat proyek',
        dokumen.bytes,
      ),
    );
  }

  // Muat anggota dan dengarkan perubahan data tim
  _muatAnggotaTim();
  _dengarkanAnggotaTim();
}
  @override
  void dispose() {
    final channel = _anggotaChannel;
    if (channel != null) unawaited(Supabase.instance.client.removeChannel(channel).then<void>((_) {}));
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _muatAnggotaTim() async {
    final projectId = widget.projek.id;
    if (projectId == null) return;
    if (mounted) setState(() => _memuatAnggotaTim = true);
    try {
      final daftar = await ProjekService().muatAnggotaProyek(projectId);
      if (!mounted) return;
      setState(() {
        _anggotaTim = daftar;
        _memuatAnggotaTim = false;
      });
    } catch (error) {
      debugPrint('Gagal memuat anggota proyek: $error');
      if (mounted) setState(() => _memuatAnggotaTim = false);
    }
  }

  void _dengarkanAnggotaTim() {
    final projectId = widget.projek.id;
    if (projectId == null) return;
    _anggotaChannel = Supabase.instance.client
        .channel('anggota-proyek-$projectId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'project_members',
          callback: (_) => _muatAnggotaTim(),
        )
        .subscribe();
  }

  Widget _kartuAnggotaTim() {
    if (widget.projek.id == null) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.groups_outlined, size: 18, color: biru),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'Anggota Tim',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: gelap),
                ),
              ),
              Text(
                _memuatAnggotaTim ? 'Memuat…' : '${_anggotaTim.length} orang',
                style: const TextStyle(fontSize: 11, color: abu),
              ),
            ],
          ),
          const SizedBox(height: 9),
          if (_memuatAnggotaTim && _anggotaTim.isEmpty)
            const LinearProgressIndicator(minHeight: 2)
          else if (_anggotaTim.isEmpty)
            const Text('Belum ada anggota yang tercatat.', style: TextStyle(fontSize: 11, color: abu))
          else
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: _anggotaTim.map((anggota) {
                final inisial = anggota.nama.trim().isEmpty
                    ? '?'
                    : anggota.nama.trim().characters.first.toUpperCase();
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDF3FF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 10,
                        backgroundColor: const Color(0xFFD5E3FA),
                        child: Text(inisial, style: const TextStyle(fontSize: 9, color: biru, fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        anggota.jenis == 'pemilik' ? '${anggota.nama} · Pemilik' : anggota.nama,
                        style: const TextStyle(fontSize: 10, color: gelap, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  String _tanggal(DateTime d) {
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
    return '${d.day} ${bulan[d.month - 1]} ${d.year}';
  }

  String _tenggat() {
    final sekarang = DateTime.now();
    final d = widget.projek.deadline;
    final hari = DateTime.utc(d.year, d.month, d.day)
        .difference(DateTime.utc(sekarang.year, sekarang.month, sekarang.day))
        .inDays;
    final label = hari > 0
        ? '$hari Hari Lagi'
        : (hari == 0 ? 'Hari Ini' : 'Terlambat ${-hari} Hari');
    return '$label (${_tanggal(d)})';
  }

  String _jam() {
    final n = DateTime.now();
    return '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
  }

  void _keBawah() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _kirim() {
    final teks = _input.text.trim();
    if (teks.isEmpty) return;
    setState(() {
      _pesan.add(_PesanTim(teks, _jam(), 'Saya', true));
    });
    _input.clear();
    _keBawah();
  }

Future<void> _pilihFile({bool dariObrolan = false}) async {
  if (_memilih || !mounted) return;

  setState(() {
    _memilih = true;
  });

  try {
    final hasil = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'fig', 'zip'],
      withData: true,
      allowMultiple: false,
    );

    if (!mounted || hasil == null || hasil.files.isEmpty) {
      return;
    }

    final file = hasil.files.single;
    final ekstensi = file.extension?.toLowerCase();

    // Validasi format file
    if (ekstensi == null ||
        !{'pdf', 'fig', 'zip'}.contains(ekstensi)) {
      pesan(context, 'Format file harus PDF, FIG, atau ZIP.');
      return;
    }

    final bytes = file.bytes;

    // Validasi ukuran maksimal 25 MB
    if (file.size > _maxBytes ||
        (bytes != null && bytes.length > _maxBytes)) {
      pesan(context, 'Ukuran file maksimal 25 MB.');
      return;
    }

    // Validasi isi file
    if (bytes == null || bytes.isEmpty) {
      pesan(context, 'File kosong atau tidak dapat dibaca.');
      return;
    }

    final totalBytes = bytes.length;

    final ukuran = totalBytes >= 1000000
        ? '${(totalBytes / 1000000).toStringAsFixed(1)} MB'
        : '${(totalBytes / 1000).toStringAsFixed(1)} KB';

    // Simpan lampiran
    setState(() {
      _dokumen.add(
        _Lampiran(
          file.name,
          ukuran,
          'Saya • Baru saja',
          bytes,
        ),
      );

      if (dariObrolan) {
        _pesan.add(
          _PesanTim(
            '📎 ${file.name}',
            _jam(),
            'Saya',
            true,
          ),
        );
      }
    });

    if (dariObrolan) {
      _keBawah();
    }

    pesan(context, 'File berhasil ditambahkan.');

  } catch (error, stackTrace) {
    debugPrint('Gagal memilih file: $error');
    debugPrintStack(stackTrace: stackTrace);

    if (mounted) {
      pesan(context, 'Gagal memilih file. Coba lagi.');
    }
  } finally {
    if (mounted) {
      setState(() {
        _memilih = false;
      });
    }
  }
}
  Future<void> _hapusFile(_Lampiran file) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Lampiran?'),
        content: Text(
          'Apakah kamu yakin ingin menghapus file "${file.nama}"?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton.icon(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Hapus'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );

    if (konfirmasi != true || !mounted) return;

    setState(() {
      _dokumen.remove(file);
    });

    pesan(context, 'File berhasil dihapus.');
  }
  Future<void> _unduh(_Lampiran file) async {
    final bytes = file.bytes;
    if (bytes == null) {
      pesan(context, 'File asli tidak tersedia di sesi ini.');
      return;
    }
    try {
      await FilePicker.platform.saveFile(fileName: file.nama, bytes: bytes);
    } catch (_) {
      if (mounted) pesan(context, 'Gagal menyimpan file.');
    }
  }

  Widget _ringkasan() => Container(
    width: double.infinity,
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    padding: const EdgeInsets.all(14),
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.projek.nama,
          style: const TextStyle(
            fontSize: 17,
            color: gelap,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEEEE),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.schedule,
                    color: Color(0xFFB00020),
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _tenggat(),
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFFB00020),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${_anggotaTim.isEmpty ? widget.projek.anggota : _anggotaTim.length}/${widget.projek.kapasitas} Anggota',
              style: const TextStyle(color: abu, fontSize: 12),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _pilihanTab(int index, String label, IconData icon) => Expanded(
    child: Padding(
      padding: const EdgeInsets.all(3),
      child: Material(
        color: _tab == index ? biru : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() {
            _tab = index;
          }),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 17,
                  color: _tab == index ? Colors.white : gelap,
                ),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                    color: _tab == index ? Colors.white : gelap,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _tabs() => Container(
    margin: const EdgeInsets.symmetric(horizontal: 18),
    decoration: BoxDecoration(
      color: const Color(0xFFE6EEFC),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFB8C8DF)),
    ),
    child: Row(
      children: [
        _pilihanTab(0, 'Lampiran', Icons.description_outlined),
        _pilihanTab(1, 'Obrolan', Icons.chat_bubble_outline),
      ],
    ),
  );

  Widget _bubble(_PesanTim item) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Row(
      mainAxisAlignment: item.sendiri
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!item.sendiri) ...[
          const CircleAvatar(
            radius: 13,
            backgroundColor: _panel,
            child: Icon(Icons.person, size: 16, color: biru),
          ),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Column(
            crossAxisAlignment: item.sendiri
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!item.sendiri) ...[
                    Text(
                      item.pengirim,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Text(
                    item.waktu,
                    style: const TextStyle(fontSize: 11, color: abu),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Container(
                constraints: const BoxConstraints(maxWidth: 280),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: item.sendiri ? _teal : _panel,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  item.teks,
                  style: TextStyle(
                    fontSize: 13,
                    color: item.sendiri ? Colors.white : gelap,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _obrolan() => Column(
    children: [
      Expanded(
        child: _pesan.isEmpty
            ? const Center(
                child: Text(
                  'Belum ada obrolan tim.',
                  style: TextStyle(color: abu),
                ),
              )
            : ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
                itemCount: _pesan.length,
                itemBuilder: (_, i) => _bubble(_pesan[i]),
              ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Tambahkan lampiran',
              style: IconButton.styleFrom(backgroundColor: _panel),
              onPressed: _memilih ? null : () => _pilihFile(dariObrolan: true),
              icon: const Icon(Icons.attach_file, color: gelap),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: TextField(
                controller: _input,
                minLines: 1,
                maxLines: 3,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _kirim(),
                decoration: InputDecoration(
                  hintText: 'Ketik pesan untuk tim...',
                  hintStyle: const TextStyle(fontSize: 13, color: abu),
                  filled: true,
                  fillColor: _panel,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 5),
            IconButton(
              tooltip: 'Kirim pesan',
              style: IconButton.styleFrom(
                backgroundColor: biru,
                foregroundColor: Colors.white,
              ),
              onPressed: _kirim,
              icon: const Icon(Icons.send_outlined, size: 19),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _kartuFile(_Lampiran file) {
    final pdf = file.nama.toLowerCase().endsWith('.pdf');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: pdf ? const Color(0xFFFFEEEE) : const Color(0xFFE4ECFA),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              pdf
                  ? Icons.picture_as_pdf_outlined
                  : Icons.insert_drive_file_outlined,
              color: pdf ? Colors.red : biru,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.nama,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: gelap,
                  ),
                ),
                Text(
                  '${file.ukuran} • ${file.keterangan}',
                  style: const TextStyle(fontSize: 11, color: abu),
                ),
                if (file.bytes == null)
                  const Text(
                    'File asli tidak tersedia',
                    style: TextStyle(fontSize: 10, color: abu),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Unduh ${file.nama}',
            onPressed: () => _unduh(file),
            style: IconButton.styleFrom(backgroundColor: _panel),
            icon: const Icon(Icons.download_outlined, size: 19, color: gelap),
          ),
            if (widget.pemilik)
              IconButton(
                tooltip: 'Hapus ${file.nama}',
                onPressed: () => _hapusFile(file),
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFFFFEEEE),
                ),
                icon: const Icon(
                  Icons.delete_outline,
                  size: 19,
                  color: Colors.red,
                ),
              ),
        ],
      ),
    );
  }

  Widget _lampiran() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
    children: [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            const CircleAvatar(
              radius: 24,
              backgroundColor: Color(0xFFD7E2F5),
              child: Icon(Icons.cloud_upload_outlined, color: hijau),
            ),
            const SizedBox(height: 8),
            const Text(
              'Unggah Dokumen Projek',
              style: TextStyle(fontWeight: FontWeight.bold, color: gelap),
            ),
            const Text(
              'Format PDF, Figma (.fig), ZIP maks 25 MB',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: abu),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: hijau,
                elevation: 0,
              ),
              onPressed: _memilih ? null : () => _pilihFile(),
              icon: const Icon(Icons.upload_file, size: 17),
              label: Text(_memilih ? 'Memilih...' : 'Pilih File'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      ..._dokumen.map(_kartuFile),
      Center(
        child: Text(
          '${_dokumen.length} Dokumen',
          style: const TextStyle(fontSize: 12, color: abu),
        ),
      ),
      const SizedBox(height: 8),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    resizeToAvoidBottomInset: true,
    appBar: AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      leading: Padding(
        padding: const EdgeInsets.all(7),
        child: IconButton(
          style: IconButton.styleFrom(backgroundColor: _panel),
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Kembali',
          onPressed: () => Navigator.pop(context),
        ),
      ),
      title: Text(
        widget.pemilik ? 'Kelola Projek' : 'Halaman Projek',
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: gelap,
        ),
      ),
    ),
    body: Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFFBBD1EE), Color(0xFFBBD1EE)],
          stops: [0, .44, 1],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: Column(
              children: [
                _ringkasan(),
                _kartuAnggotaTim(),
                _tabs(),
                const SizedBox(height: 5),
                Expanded(
                  child: IndexedStack(
                    index: _tab,
                    children: [_lampiran(), _obrolan()],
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
