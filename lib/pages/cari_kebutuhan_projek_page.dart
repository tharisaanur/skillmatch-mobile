import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

typedef _Saran = ({String nama, double? lebar});

const _saranRole = <_Saran>[
  (nama: 'Mobile Developer', lebar: 127),
  (nama: 'Data Analyst', lebar: 100),
  (nama: 'System Analyst', lebar: 104),
  (nama: 'QA', lebar: 37),
  (nama: 'Graphic Designer', lebar: 106),
  (nama: 'DevOps', lebar: 62),
  (nama: 'UI/UX Designer', lebar: 99),
  (nama: 'Backend Developer', lebar: 125),
  (nama: 'Frontend Developer', lebar: 127),
  (nama: 'Copywriter', lebar: 83),
];

const _saranKeahlian = <_Saran>[
  (nama: 'Flutter', lebar: 71),
  (nama: 'JavaScript', lebar: 87),
  (nama: 'Design System', lebar: 106),
  (nama: 'Laravel', lebar: 68),
  (nama: 'Figma', lebar: 52),
  (nama: 'Canva', lebar: 50),
  (nama: 'Deployment & Jaringan', lebar: 143),
  (nama: 'Python', lebar: 68),
  (nama: 'SQL', lebar: 39),
  (nama: 'Firebase', lebar: 61),
  (nama: 'Python data analisis', lebar: 143),
  (nama: 'Ilustrator', lebar: 66),
];

Future<String?> cariRoleProjek(BuildContext context) {
  return _bukaPencarian(context, label: 'role', saran: _saranRole);
}

Future<String?> cariKeahlianProjek(
  BuildContext context, {
  Iterable<String> options = const [],
}) {
  return _bukaPencarian(
    context,
    label: 'keahlian',
    saran: _saranKeahlian,
    options: options,
  );
}

Future<String?> _bukaPencarian(
  BuildContext context, {
  required String label,
  required List<_Saran> saran,
  Iterable<String> options = const [],
}) {
  final daftar = {for (final item in saran) item.nama.toLowerCase(): item};
  for (final option in options) {
    final nama = option.trim();
    if (nama.isEmpty) continue;
    daftar.putIfAbsent(nama.toLowerCase(), () => (nama: nama, lebar: null));
  }

  return Navigator.of(context).push<String>(
    MaterialPageRoute(
      builder: (_) => _CariKebutuhanProjekPage(
        label: label,
        saran: daftar.values.toList(growable: false),
      ),
    ),
  );
}

class _CariKebutuhanProjekPage extends StatefulWidget {
  const _CariKebutuhanProjekPage({required this.label, required this.saran});

  final String label;
  final List<_Saran> saran;

  @override
  State<_CariKebutuhanProjekPage> createState() =>
      _CariKebutuhanProjekPageState();
}

class _CariKebutuhanProjekPageState extends State<_CariKebutuhanProjekPage> {
  static const _teks = Color(0xFF111827);
  static const _latar = Color(0xFFF8FAFF);
  static const _garis = Color(0xFFE2E8F0);
  static const _warnaSaran = Color(0xFFBFD6F4);

  String _query = '';

  void _pilih(String nama) {
    Navigator.of(context).pop(nama);
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final hasil = widget.saran.where(
      (item) => item.nama.toLowerCase().contains(query),
    );
    final namaKustom = _query.trim();
    final dapatTambah =
        query.isNotEmpty &&
        !hasil.any((item) => item.nama.toLowerCase() == query);
    final gayaInput = GoogleFonts.plusJakartaSans(fontSize: 13, color: _teks);
    final gayaSaran = GoogleFonts.plusJakartaSans(
      fontSize: 12,
      color: _teks,
      height: 1.5,
      fontWeight: FontWeight.w500,
    );

    return Scaffold(
      backgroundColor: _latar,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 17, 23, 0),
              child: Column(
                children: [
                  Container(
                    constraints: const BoxConstraints(minHeight: 52),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: _garis),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Kembali',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.chevron_left,
                            color: _teks,
                            size: 22,
                          ),
                        ),
                        Expanded(
                          child: TextField(
                            autofocus: true,
                            style: gayaInput,
                            textInputAction: TextInputAction.done,
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(50),
                            ],
                            onChanged: (value) =>
                                setState(() => _query = value),
                            onSubmitted: (value) {
                              final nama = value.trim();
                              if (nama.isEmpty) return;
                              final cocok = hasil
                                  .where(
                                    (item) =>
                                        item.nama.toLowerCase() ==
                                        nama.toLowerCase(),
                                  )
                                  .firstOrNull;
                              _pilih(cocok?.nama ?? nama);
                            },
                            decoration: InputDecoration(
                              isDense: true,
                              hintText:
                                  '+ Tambah ${widget.label} yang dibutuhkan',
                              hintStyle: gayaInput.copyWith(
                                color: const Color(0xFF64748B),
                              ),
                              contentPadding: const EdgeInsets.only(
                                right: 12,
                                top: 10,
                                bottom: 10,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 9),
                  Expanded(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 8,
                          children: [
                            for (final item in hasil)
                              _pilihan(
                                item.nama,
                                item.nama,
                                gayaSaran,
                                item.lebar,
                              ),
                            if (dapatTambah)
                              _pilihan(
                                '+ Tambah $namaKustom',
                                namaKustom,
                                gayaSaran,
                                null,
                              ),
                          ],
                        ),
                      ),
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

  Widget _pilihan(String label, String value, TextStyle gaya, double? lebar) {
    final bentuk = BorderRadius.circular(12);
    return Material(
      color: _warnaSaran,
      borderRadius: bentuk,
      child: InkWell(
        borderRadius: bentuk,
        onTap: () => _pilih(value),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: (lebar ?? 0) * MediaQuery.textScalerOf(context).scale(1),
            minHeight: 23,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Align(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(label, style: gaya, textAlign: TextAlign.center),
            ),
          ),
        ),
      ),
    );
  }
}
