import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profil.dart';
import '../models/profil_tambahan.dart';
import '../services/profil_service.dart';
import '../widgets/profil_ui.dart';
import '../widgets/ui.dart';
import 'skill_page.dart';

typedef HasilEditProfil = ({Profil profil, ProfilTambahan tambahan});

class EditProfilPage extends StatefulWidget {
  final Profil profil;
  final ProfilTambahan tambahan;
  final String email;
  final ProfilService? service;

  const EditProfilPage({
    super.key,
    required this.profil,
    required this.tambahan,
    required this.email,
    this.service,
  });

  @override
  State<EditProfilPage> createState() => _EditProfilPageState();
}

class _EditProfilPageState extends State<EditProfilPage> {
  final _form = GlobalKey<FormState>();
  static const _batasSimpan = Duration(seconds: 15);
  late final _service = widget.service ?? ProfilService();
  late final _nama = TextEditingController(text: widget.profil.namaLengkap);
  late final _prodi = TextEditingController(text: widget.profil.programStudi);
  late final _email = TextEditingController(text: widget.email);
  late final _semester = TextEditingController(
    text: widget.profil.semester?.toString(),
  );
  late final _universitas = TextEditingController(
    text: widget.tambahan.universitas,
  );
  late bool _tersedia = widget.profil.tersedia;
  Uint8List? _foto;
  late String? _fotoUrl = widget.tambahan.fotoUrl;
  String _ekstensiFoto = 'jpg';
  bool _hapusFoto = false;
  late List<String> _skills = List.of(widget.profil.skills);
  bool _sibuk = false;
  bool _memilihFoto = false;

  @override
  void dispose() {
    _nama.dispose();
    _prodi.dispose();
    _email.dispose();
    _semester.dispose();
    _universitas.dispose();
    super.dispose();
  }

  Future<void> _pilihFoto() async {
    if (_memilihFoto) return;
    setState(() => _memilihFoto = true);
    try {
      final pilihan = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png'],
        withData: true,
      );
      if (!mounted || pilihan == null) return;
      final file = pilihan.files.single;
      final foto = file.bytes;
      final ekstensi = (file.extension ?? '').toLowerCase();
      if (file.size > 2 * 1024 * 1024 ||
          foto == null ||
          !['jpg', 'jpeg', 'png'].contains(ekstensi) ||
          !_formatFotoValid(foto)) {
        pesan(context, 'Pilih file JPG atau PNG dengan ukuran maksimal 2 MB.');
        return;
      }
      setState(() {
        _foto = foto;
        _fotoUrl = null;
        _ekstensiFoto = ekstensi == 'jpeg' ? 'jpg' : ekstensi;
        _hapusFoto = false;
      });
    } catch (_) {
      if (mounted) pesan(context, 'Gagal membuka foto. Coba lagi.');
    } finally {
      if (mounted) setState(() => _memilihFoto = false);
    }
  }

  bool _formatFotoValid(Uint8List foto) {
    const png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
    if (foto.length < png.length) return false;
    final jpeg = foto[0] == 0xFF && foto[1] == 0xD8 && foto[2] == 0xFF;
    return jpeg || png.indexed.every((part) => foto[part.$1] == part.$2);
  }

  Future<void> _kelolaSkills() async {
    final pilihan = await Navigator.push<List<String>>(
      context,
      MaterialPageRoute(
        builder: (context) => SkillPage(
          initial: _skills,
          edit: true,
          onSaved: () {},
          onSelection: (skills) => Navigator.pop(context, skills),
        ),
      ),
    );
    if (mounted && pilihan != null) setState(() => _skills = pilihan);
  }

  Future<void> _tambahSkill() async {
    if (_skills.length >= 30) {
      pesan(context, 'Maksimal 30 keahlian.');
      return;
    }
    String input = '';
    final pilihan = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tambahkan Keahlian'),
        content: TextField(
          autofocus: true,
          maxLength: 50,
          decoration: const InputDecoration(hintText: 'Contoh: Desain Grafis'),
          onChanged: (value) => input = value,
          onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, input.trim()),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
    if (!mounted || pilihan == null || pilihan.isEmpty) return;
    if (_skills.any((skill) => skill.toLowerCase() == pilihan.toLowerCase())) {
      pesan(context, 'Keahlian sudah ditambahkan.');
      return;
    }
    setState(() => _skills.add(pilihan));
  }

  Future<void> _simpan() async {
    if (_sibuk || _memilihFoto || _form.currentState?.validate() != true) {
      return;
    }
    if (_skills.length < 3) {
      pesan(context, 'Pilih minimal 3 keahlian.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _sibuk = true);
    final sebelumnya = widget.profil;
    final nama = _nama.text.trim();
    final inputProdi = _prodi.text.trim();
    final prodi = inputProdi.isEmpty ? null : inputProdi;
    final semester = int.tryParse(_semester.text.trim());
    final universitasBaru = _universitas.text.trim();
    final tambahanBerubah =
        universitasBaru != widget.tambahan.universitas ||
        _foto != null ||
        _hapusFoto;
    final skillsBerubah =
        sebelumnya.skills.length != _skills.length ||
        !sebelumnya.skills.every(_skills.contains);
    var akunTersimpan = false;
    HasilEditProfil? hasil;
    try {
      if (nama != sebelumnya.namaLengkap ||
          prodi != sebelumnya.programStudi ||
          semester != sebelumnya.semester ||
          _tersedia != sebelumnya.tersedia) {
        final diperbarui = await _service
            .updateProfil(nama, prodi, semester, _tersedia)
            .timeout(_batasSimpan);
        if (!diperbarui) {
          _gagalSimpan('Profil tidak bisa diperbarui. Coba masuk ulang.');
          return;
        }
        akunTersimpan = true;
      }
      if (skillsBerubah) {
        await _service.simpanSkills(_skills).timeout(_batasSimpan);
        akunTersimpan = true;
      }
      var tambahanTersimpan = widget.tambahan;
      if (tambahanBerubah) {
        tambahanTersimpan = await _service
            .updateProfilTambahan(
              universitas: universitasBaru,
              fotoBaru: _foto,
              ekstensiFoto: _ekstensiFoto,
              hapusFoto: _hapusFoto,
            )
            .timeout(_batasSimpan);
      }
      hasil = (
        profil: Profil(
          id: sebelumnya.id,
          namaLengkap: nama,
          programStudi: prodi,
          semester: semester,
          tersedia: _tersedia,
          skills: List.unmodifiable(_skills),
        ),
        tambahan: tambahanTersimpan,
      );
    } on TimeoutException {
      _gagalSimpan(
        'Server belum merespons. Periksa koneksi dan coba lagi.',
        sebagian: akunTersimpan,
      );
    } on AuthException {
      _gagalSimpan('Sesi login telah berakhir. Silakan masuk ulang.');
    } on PostgrestException catch (error) {
      debugPrint('Simpan profil gagal dengan kode Supabase: ${error.code}');
      _gagalSimpan(switch (error.code) {
        'PGRST301' ||
        'PGRST303' => 'Sesi login telah berakhir. Silakan masuk ulang.',
        '42501' => 'Akun tidak diizinkan memperbarui profil.',
        '23514' => 'Data profil ditolak. Periksa nama dan semester.',
        _ => 'Gagal menyimpan profil. Coba lagi.',
      }, sebagian: akunTersimpan);
    } catch (error) {
      debugPrint('Simpan profil gagal: $error');
      _gagalSimpan(
        'Gagal menyimpan profil. Coba lagi.',
        sebagian: akunTersimpan,
      );
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
    if (mounted && hasil != null) Navigator.pop(context, hasil);
  }

  void _gagalSimpan(String pesanGagal, {bool sebagian = false}) {
    if (!mounted) return;
    pesan(
      context,
      sebagian ? 'Sebagian perubahan sudah tersimpan. $pesanGagal' : pesanGagal,
    );
  }

  Widget _fotoCard() => KartuProfil(
    radius: 12,
    padding: 12,
    child: Row(
      children: [
        AvatarProfil(
          foto: _foto,
          fotoUrl: _fotoUrl,
          tooltip: 'Ganti foto profil',
          onTap: _sibuk || _memilihFoto ? null : _pilihFoto,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ValueListenableBuilder(
                valueListenable: _nama,
                builder: (context, value, _) => Text(
                  value.text.trim().isEmpty
                      ? widget.profil.namaLengkap
                      : value.text.trim(),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: profilGelap,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Text(
                'Format JPG, PNG. Maks 2 MB',
                style: TextStyle(color: profilAbu, fontSize: 10),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TombolProfil(
                      label: 'Ganti Foto',
                      ikon: Icons.image_outlined,
                      tinggi: 27,
                      latar: const Color(0xFFF5F9FF),
                      garis: const Color(0xFFB6CEF4),
                      onPressed: _memilihFoto ? null : _pilihFoto,
                    ),
                  ),
                  const SizedBox(width: 8),
                  TombolProfil(
                    label: 'Hapus',
                    ikon: Icons.delete_outline,
                    tinggi: 27,
                    warna: const Color(0xFFE11D48),
                    latar: const Color(0xFFFFF6F7),
                    garis: const Color(0xFFFECDD3),
                    onPressed: _foto == null && _fotoUrl == null
                        ? null
                        : () => setState(() {
                            _foto = null;
                            _fotoUrl = null;
                            _hapusFoto = true;
                          }),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _label(IconData ikon, String judul) => Row(
    children: [
      Icon(ikon, size: 13, color: profilBiru),
      const SizedBox(width: 5),
      Text(
        judul,
        style: const TextStyle(
          color: Color(0xFF334155),
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );

  InputDecoration _dekorasi({
    String? hint,
    IconData? ikon,
    Color garis = profilGaris,
    double paddingVertikal = 8,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: garis),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: profilHint, fontSize: 12),
      contentPadding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: paddingVertikal,
      ),
      isDense: true,
      prefixIcon: ikon == null ? null : Icon(ikon, size: 14, color: profilHint),
      prefixIconConstraints: const BoxConstraints(minWidth: 35),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(
          color: garis == profilGaris ? profilBiru : garis,
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required String hint,
    required IconData ikon,
    IconData? ikonInput,
    required TextEditingController controller,
    TextInputType keyboard = TextInputType.text,
    String? Function(String?)? validator,
    bool readOnly = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _label(ikon, label),
      const SizedBox(height: 4),
      Semantics(
        label: label,
        child: TextFormField(
          controller: controller,
          readOnly: readOnly,
          validator: validator,
          keyboardType: keyboard,
          style: const TextStyle(color: profilGelap, fontSize: 12),
          decoration: _dekorasi(hint: hint, ikon: ikonInput ?? ikon),
        ),
      ),
    ],
  );

  Widget _keahlian() => KartuProfil(
    radius: 12,
    padding: 12,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.star_rounded, size: 14, color: Color(0xFFF59E0B)),
            const SizedBox(width: 4),
            const Expanded(
              child: Text(
                'Keahlian Utama',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: profilGelap,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: _kelolaSkills,
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.edit_outlined, size: 12),
              label: const Text('Kelola Keahlian'),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 24),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: profilBiru,
                textStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final skill in _skills)
              ActionChip(
                onPressed: () => setState(() => _skills.remove(skill)),
                tooltip: 'Hapus $skill',
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(skill, overflow: TextOverflow.ellipsis),
                    ),
                    const SizedBox(width: 3),
                    const Icon(Icons.close, size: 11, color: profilHint),
                  ],
                ),
                labelStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: profilBiru,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
                backgroundColor: const Color(0xFFC9F6EA),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 7),
                labelPadding: EdgeInsets.zero,
                visualDensity: const VisualDensity(vertical: -4),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ActionChip(
              onPressed: _tambahSkill,
              avatar: const Icon(Icons.add, color: profilAbu, size: 12),
              label: const Text('Tambah'),
              labelStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: profilAbu,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                letterSpacing: 0,
              ),
              backgroundColor: const Color(0xFFF1F5F9),
              shape: const StadiumBorder(side: BorderSide(color: profilGaris)),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              labelPadding: EdgeInsets.zero,
              visualDensity: const VisualDensity(vertical: -4),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ],
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_sibuk,
    child: Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Color(0xFFF1F5F9)),
        ),
        centerTitle: false,
        toolbarHeight: 70,
        titleSpacing: 5,
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: _sibuk ? null : () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back,
            size: 21,
            color: Color(0xFF334155),
          ),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Edit Profile Saya',
              style: TextStyle(
                color: profilGelap,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
              ),
            ),
            SizedBox(height: 3),
            Text(
              'Perbarui informasi profil Anda di sini',
              style: TextStyle(
                color: profilAbu,
                fontSize: 12,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Form(
          key: _form,
          child: AbsorbPointer(
            absorbing: _sibuk,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                _fotoCard(),
                const SizedBox(height: 10),
                _field(
                  label: 'Nama Lengkap',
                  hint: 'Masukkan nama lengkap',
                  ikon: Icons.person_outline,
                  ikonInput: Icons.account_circle_outlined,
                  controller: _nama,
                  validator: (value) {
                    final panjang = (value ?? '').trim().length;
                    return panjang < 1 || panjang > 100
                        ? 'Nama harus 1–100 karakter'
                        : null;
                  },
                ),
                const SizedBox(height: 9),
                _field(
                  label: 'Program Studi',
                  hint: 'Masukkan program studi (cth: Teknik Informatika)',
                  ikon: Icons.school_outlined,
                  controller: _prodi,
                ),
                const SizedBox(height: 9),
                _field(
                  label: 'Email',
                  hint: 'Email akun',
                  ikon: Icons.mail_outline,
                  controller: _email,
                  readOnly: true,
                ),
                const SizedBox(height: 9),
                _field(
                  label: 'Semester',
                  hint: 'Contoh: 4',
                  ikon: Icons.calendar_month_outlined,
                  ikonInput: Icons.tag,
                  controller: _semester,
                  keyboard: TextInputType.number,
                  validator: (value) {
                    final input = (value ?? '').trim();
                    if (input.isEmpty) return null;
                    final nomor = int.tryParse(input);
                    return nomor == null || nomor < 1 || nomor > 14
                        ? 'Semester harus 1–14'
                        : null;
                  },
                ),
                const SizedBox(height: 9),
                _field(
                  label: 'Universitas',
                  hint: 'Masukkan nama universitas',
                  ikon: Icons.account_balance_outlined,
                  controller: _universitas,
                  validator: (value) => (value ?? '').trim().length > 150
                      ? 'Nama universitas maksimal 150 karakter'
                      : null,
                ),
                const SizedBox(height: 9),
                const SizedBox(height: 10),
                _keahlian(),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: TombolProfil(
                label: 'Batal',
                ikon: Icons.close,
                warna: const Color(0xFF334155),
                garis: const Color(0xFFCBD5E1),
                onPressed: _sibuk ? null : () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x40004AC6),
                      blurRadius: 7,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: TombolProfil(
                  label: _sibuk ? 'Menyimpan…' : 'Simpan Perubahan',
                  ikon: Icons.save_outlined,
                  warna: Colors.white,
                  latar: profilBiru,
                  garis: profilBiru,
                  onPressed: _sibuk || _memilihFoto ? null : _simpan,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
