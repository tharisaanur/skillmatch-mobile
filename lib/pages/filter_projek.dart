import 'package:flutter/material.dart';

import '../widgets/projek_ui.dart';

Future<int?> bukaFilter(BuildContext context, int awal) =>
    showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0xA0DFEFF4),
      constraints: const BoxConstraints(maxWidth: 650),
      builder: (context) => FractionallySizedBox(
        heightFactor: .895,
        child: _FilterProjek(awal: awal),
      ),
    );

class _FilterProjek extends StatefulWidget {
  const _FilterProjek({required this.awal});

  final int awal;

  @override
  State<_FilterProjek> createState() => _FilterProjekState();
}

class _FilterProjekState extends State<_FilterProjek> {
  static const _pilihan = {
    0: 'Semua Deadline',
    7: 'Dalam 1 Minggu',
    30: 'Dalam 1 Bulan',
    90: 'Dalam 3 Bulan',
  };

  late int _terpilih = widget.awal;

  void _pilih(int? nilai) {
    if (nilai != null) setState(() => _terpilih = nilai);
  }

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        Container(
          width: 48,
          height: 6,
          margin: const EdgeInsets.only(top: 12, bottom: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFD6E1E9),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 48),
                child: Text(
                  'Pengaturan Pencarian',
                  textAlign: TextAlign.center,
                  style: teksProjek(16, bobot: FontWeight.w700),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Tutup filter',
                  icon: const Icon(Icons.close, size: 20, color: projekAbu),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RadioGroup<int>(
            groupValue: _terpilih,
            onChanged: _pilih,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 14),
              children: [
                const Center(child: _IlustrasiDeadline()),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      color: projekHijau,
                      size: 30,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Deadline Projek',
                        style: teksProjek(18, bobot: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Pilih rentang waktu deadline projek yang ingin kamu lihat.',
                  style: teksProjek(12, warna: projekAbu, tinggi: 1.45),
                ),
                const SizedBox(height: 28),
                for (final (index, item) in _pilihan.entries.indexed) ...[
                  if (index > 0) const SizedBox(height: 10),
                  _opsi(item),
                ],
              ],
            ),
          ),
        ),
        const Divider(height: 1, color: projekGaris),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(24, 8, 24, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ElevatedButton(
                style: tombolProjek(52),
                onPressed: () => Navigator.pop(context, _terpilih),
                child: const Text('Terapkan Filter'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: projekHijau,
                  minimumSize: const Size(0, 52),
                  side: const BorderSide(width: 2, color: Color(0xCC007B6E)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: teksProjek(14, bobot: FontWeight.w700),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => _pilih(0),
                child: const Text('Reset'),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _opsi(MapEntry<int, String> item) {
    final aktif = _terpilih == item.key;
    final radius = BorderRadius.circular(16);
    return Ink(
      decoration: BoxDecoration(
        gradient: aktif
            ? const LinearGradient(
                colors: [Color(0xFFF0F7FA), Color(0xFFF5F9FF)],
              )
            : null,
        border: Border.all(
          width: aktif ? 2 : 1,
          color: aktif ? const Color(0xB3004AC6) : projekGaris,
        ),
        borderRadius: radius,
      ),
      child: InkWell(
        onTap: () => _pilih(item.key),
        borderRadius: radius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            child: Row(
              children: [
                Radio<int>(
                  value: item.key,
                  fillColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? projekBiru
                        : const Color(0xFFCBD5E1),
                  ),
                ),
                Expanded(
                  child: Text(
                    item.value,
                    style: teksProjek(
                      13,
                      bobot: aktif ? FontWeight.w700 : FontWeight.w400,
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

class _IlustrasiDeadline extends StatelessWidget {
  const _IlustrasiDeadline();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 208,
      height: 144,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 208,
            height: 124,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFE5F5F4), Color(0xFFE9F1FE)],
              ),
              borderRadius: BorderRadius.circular(80),
            ),
          ),
          Transform.rotate(
            angle: -.02,
            child: Container(
              width: 144,
              height: 112,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x23000000),
                    blurRadius: 12,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Container(
                    height: 32,
                    color: projekHijau,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < 3; i++)
                          Container(
                            margin: const EdgeInsets.only(top: 2),
                            width: 8,
                            height: 14,
                            decoration: BoxDecoration(
                              color: const Color(0x80334155),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.white),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 14),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (var i = 0; i < 8; i++)
                          Container(
                            width: 25,
                            height: 12,
                            decoration: BoxDecoration(
                              color: switch (i) {
                                5 || 6 => projekBiru,
                                7 => const Color(0xFFF1F5F9),
                                _ => const Color(0xFFCAF9EC),
                              },
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: 19,
            bottom: 8,
            child: Container(
              width: 56,
              height: 56,
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: projekHijau,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x29000000),
                    blurRadius: 8,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: projekBiru,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.schedule,
                  size: 25,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          Positioned(
            top: 12,
            right: 16,
            child: Transform.rotate(
              angle: .45,
              child: Container(
                width: 17,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFB718),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
