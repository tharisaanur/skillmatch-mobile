import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skillmatch1/models/profil.dart';
import 'package:skillmatch1/models/profil_tambahan.dart';
import 'package:skillmatch1/pages/edit_profil_page.dart';
import 'package:skillmatch1/services/profil_service.dart';

class _ProfilServiceUji implements ProfilService {
  final hasil = Completer<bool>();
  ({String? prodi, int? semester})? perubahan;

  @override
  Future<bool> updateProfil(
    String nama,
    String? prodi,
    int? semester,
    bool tersedia,
  ) {
    perubahan = (prodi: prodi, semester: semester);
    return hasil.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final serverMerespons in [true, false]) {
    testWidgets(
      serverMerespons
          ? 'Edit profil mengembalikan program studi dan semester yang tersimpan'
          : 'Edit profil bisa disimpan ulang ketika server tidak merespons',
      (tester) async {
        final service = _ProfilServiceUji();
        HasilEditProfil? hasil;
        const profil = Profil(
          id: 'uji',
          namaLengkap: 'Mahasiswa',
          tersedia: true,
          skills: ['Flutter', 'Figma', 'SQL'],
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    hasil = await Navigator.of(context).push<HasilEditProfil>(
                      MaterialPageRoute(
                        builder: (_) => EditProfilPage(
                          profil: profil,
                          tambahan: const ProfilTambahan(),
                          email: 'uji@example.test',
                          service: service,
                        ),
                      ),
                    );
                  },
                  child: const Text('Buka edit profil'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Buka edit profil'));
        await tester.pumpAndSettle();

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(1), 'Teknik Informatika');
        await tester.enterText(fields.at(3), '5');
        await tester.tap(find.text('Simpan Perubahan'));
        await tester.pump();

        expect(service.perubahan, (prodi: 'Teknik Informatika', semester: 5));
        expect(find.text('Menyimpan…'), findsOneWidget);

        if (serverMerespons) {
          service.hasil.complete(true);
          await tester.pumpAndSettle();
          expect(hasil?.profil.programStudi, 'Teknik Informatika');
          expect(hasil?.profil.semester, 5);
          expect(find.text('Buka edit profil'), findsOneWidget);
        } else {
          await tester.pump(const Duration(seconds: 16));
          await tester.pumpAndSettle();
          expect(hasil, isNull);
          expect(find.textContaining('Server belum merespons'), findsOneWidget);
          expect(find.text('Teknik Informatika'), findsOneWidget);
          expect(find.text('5'), findsOneWidget);
          final tombolSimpan = find.ancestor(
            of: find.text('Simpan Perubahan'),
            matching: find.byType(OutlinedButton),
          );
          expect(
            tester.widget<OutlinedButton>(tombolSimpan).onPressed,
            isNotNull,
          );
          service.hasil.complete(false);
          await tester.pump();
        }
      },
    );
  }
}
