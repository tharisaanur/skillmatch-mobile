import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/projek.dart';
import '../widgets/ui.dart';
import 'cari_kebutuhan_projek_page.dart';

class BuatProjekPage extends StatefulWidget {
  const BuatProjekPage({
    super.key,
    required this.namaPemilik,
    required this.onSave,
    this.pilihanKeahlian = const [],
  });

  final String namaPemilik;
  final Future<void> Function(Projek) onSave;
  final List<String> pilihanKeahlian;

  @override
  State<BuatProjekPage> createState() => _BuatProjekPageState();
}

class _BuatProjekPageState extends State<BuatProjekPage> {
  static const _latar = Color(0xFFF5F7FB);
  static const _tinta = Color(0xFF111827);
  static const _garis = Color(0xFFE2E8F0);
  static const _biru = Color(0xFF004AC6);
  static const _maksDokumen = 25 * 1000 * 1000;

  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _detail = TextEditingController();
  final _tenggat = TextEditingController();
  final _role = <String>[];
  final _keahlian = <String>[];
  DateTime? _tanggal;
  DokumenProjek? _dokumen;
  bool _menyimpan = false;
  bool _memilih = false;

  @override
  void dispose() {
    _nama.dispose();
    _detail.dispose();
    _tenggat.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final sekarang = DateUtils.dateOnly(DateTime.now());
    final tanggal = await showDatePicker(
      context: context,
      initialDate: _tanggal?.isBefore(sekarang) == false ? _tanggal : sekarang,
      firstDate: sekarang,
      lastDate: DateTime(sekarang.year + 10, 12, 31),
    );
    if (!mounted || tanggal == null) return;
    final bagian = [tanggal.day, tanggal.month, tanggal.year];
    setState(() {
      _tanggal = tanggal;
      _tenggat.text = bagian.join('/');
    });
  }

  Future<void> _tambahKebutuhan({required bool role}) async {
    final pencarian = role
        ? cariRoleProjek(context)
        : cariKeahlianProjek(context, options: widget.pilihanKeahlian);
    final nilai = await pencarian;
    if (!mounted || nilai == null) return;
    final pilihan = role ? _role : _keahlian;
    if (pilihan.any((item) => item.toLowerCase() == nilai.toLowerCase())) {
      pesan(context, 'Pilihan ini sudah ditambahkan.');
      return;
    }
    setState(() => pilihan.add(nilai));
  }

  Future<void> _pilihDokumen() async {
    if (_memilih) return;
    setState(() => _memilih = true);
    try {
      const ekstensi = ['pdf', 'fig', 'zip'];
      final hasil = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ekstensi,
        withReadStream: true,
      );
      if (!mounted || hasil == null) return;
      final file = hasil.files.single;
      if (!ekstensi.contains(file.extension?.toLowerCase())) {
        pesan(context, 'Format file harus PDF, FIG, atau ZIP.');
        return;
      }
      if (file.size > _maksDokumen) {
        pesan(context, 'Ukuran file maksimal 25 MB.');
        return;
      }
      final data = BytesBuilder(copy: false);
      final stream = file.readStream;
      if (stream != null) {
        await for (final bagian in stream) {
          if (!mounted) return;
          if (data.length + bagian.length > _maksDokumen) {
            pesan(context, 'Ukuran file maksimal 25 MB.');
            return;
          }
          data.add(bagian);
        }
      } else if (file.bytes != null && file.bytes!.length <= _maksDokumen) {
        data.add(file.bytes!);
      }
      if (!mounted) return;
      if (data.isEmpty) {
        pesan(context, 'File kosong atau tidak dapat dibaca.');
        return;
      }
      final bytes = data.takeBytes();
      setState(() {
        _dokumen = DokumenProjek(file.name, bytes.length, bytes: bytes);
      });
    } catch (_) {
      if (mounted) pesan(context, 'Gagal memilih file. Coba lagi.');
    } finally {
      if (mounted) setState(() => _memilih = false);
    }
  }

  Future<void> _simpan() async {
    if (_menyimpan || _memilih || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _menyimpan = true);
    try {
      await widget.onSave(
        Projek(
          _nama.text.trim(),
          _detail.text.trim(),
          widget.namaPemilik,
          _tanggal!,
          1,
          _role.length + 1,
          List.unmodifiable(_keahlian),
          roles: List.unmodifiable(_role),
          dokumen: _dokumen,
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) pesan(context, 'Gagal menyimpan projek. Coba lagi.');
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  Widget _label(String teks, {bool utama = false, double? ukuran}) => Padding(
    padding: EdgeInsets.only(bottom: utama ? 2 : 8),
    child: Text(
      teks,
      style: GoogleFonts.plusJakartaSans(
        color: _tinta,
        fontSize: ukuran ?? (utama ? 16 : 14),
        fontWeight: utama ? FontWeight.w700 : FontWeight.w600,
      ),
    ),
  );

  Widget _input(
    TextEditingController controller,
    String hint,
    String? Function(String?) validator, {
    bool multiline = false,
    VoidCallback? onTap,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _garis),
    );
    return TextFormField(
      controller: controller,
      enabled: !_menyimpan,
      readOnly: onTap != null,
      onTap: onTap,
      minLines: 1,
      maxLines: multiline ? 6 : 1,
      validator: validator,
      style: GoogleFonts.plusJakartaSans(fontSize: 14, color: _tinta),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.plusJakartaSans(fontSize: 14, color: abu),
        filled: true,
        fillColor: Colors.white,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: _biru),
        ),
        constraints: const BoxConstraints(minHeight: 52),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
      ),
    );
  }

  Widget _pemilih(
    String label,
    VoidCallback? ketuk, {
    Widget? ikon,
    double tinggi = 52,
  }) => OutlinedButton(
    onPressed: ketuk,
    style: OutlinedButton.styleFrom(
      minimumSize: Size.fromHeight(tinggi),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      foregroundColor: abu,
      backgroundColor: Colors.white,
      side: const BorderSide(color: _garis),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(fontSize: 13),
          ),
        ),
        ?ikon,
      ],
    ),
  );

  Widget _pilihan(List<String> nilai) => Wrap(
    spacing: 6,
    children: [
      for (final item in nilai)
        InputChip(
          label: Text(item),
          onDeleted: _menyimpan
              ? null
              : () => setState(() => nilai.remove(item)),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_menyimpan,
    child: Scaffold(
      backgroundColor: _latar,
      appBar: AppBar(
        backgroundColor: _latar,
        foregroundColor: _tinta,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        leadingWidth: 64,
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: _menyimpan ? null : () => Navigator.maybePop(context),
          icon: Transform.translate(
            offset: const Offset(3, 8),
            child: const Icon(Icons.chevron_left, size: 24),
          ),
        ),
        titleSpacing: 0,
        title: Transform.translate(
          offset: const Offset(0, 8),
          child: Text(
            'Buat projek baru',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: _tinta,
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 3, 24, 28),
                children: [
                  Text(
                    'Wujudkan ide bersama tim yang tepat.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      color: abu,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _label('Nama projek'),
                  _input(_nama, 'Contoh: EcoCycle Campus', (nilai) {
                    final nama = nilai?.trim() ?? '';
                    if (nama.isEmpty) return 'Masukkan nama projek.';
                    if (nama.length > 100) return 'Nama maksimal 100 karakter.';
                    return null;
                  }),
                  const SizedBox(height: 8),
                  _label('Tenggat waktu'),
                  _input(
                    _tenggat,
                    'Masukan Tanggal',
                    (_) => _tanggal == null ? 'Pilih tenggat waktu.' : null,
                    onTap: _pilihTanggal,
                  ),
                  const SizedBox(height: 8),
                  _label('Detail projek'),
                  _input(
                    _detail,
                    'Tujuan projek dan hasil yang ingin dibuat',
                    (nilai) {
                      final detail = nilai?.trim() ?? '';
                      if (detail.isEmpty) {
                        return 'Jelaskan tujuan dan hasil projek.';
                      }
                      if (detail.length > 2000) {
                        return 'Detail maksimal 2.000 karakter.';
                      }
                      return null;
                    },
                    multiline: true,
                  ),
                  const SizedBox(height: 20),
                  _label('Role Yang dibutuhkan'),
                  _pemilih(
                    '+ Tambah role yang dibutuhkan',
                    _menyimpan ? null : () => _tambahKebutuhan(role: true),
                  ),
                  if (_role.isNotEmpty) _pilihan(_role),
                  const SizedBox(height: 16),
                  _label('Keahlian yang dibutuhkan', utama: true),
                  Text(
                    'Pilih skill yang diperlukan untuk proyek ini.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: abu,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _pemilih(
                    '+ Tambah keahlian yang dibutuhkan',
                    _menyimpan ? null : () => _tambahKebutuhan(role: false),
                  ),
                  if (_keahlian.isNotEmpty) _pilihan(_keahlian),
                  const SizedBox(height: 8),
                  _label('File & Dokumen', ukuran: 13),
                  _pemilih(
                    _memilih
                        ? 'Memilih file…'
                        : _dokumen?.nama ?? 'Tambahkan File.....',
                    _menyimpan || _memilih ? null : _pilihDokumen,
                    ikon: const Icon(
                      Icons.attach_file,
                      size: 20,
                      color: Color(0xFF737373),
                    ),
                    tinggi: 48,
                  ),
                  if (_dokumen != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _menyimpan || _memilih
                            ? null
                            : () => setState(() => _dokumen = null),
                        child: const Text('Hapus lampiran'),
                      ),
                    ),
                  const SizedBox(height: 25),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: _biru,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      textStyle: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: _menyimpan || _memilih ? null : _simpan,
                    child: Text(_menyimpan ? 'Menyimpan…' : 'Unggah Projek'),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Pastikan detail proyek sudah benar sebelum diterbitkan.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: abu,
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
