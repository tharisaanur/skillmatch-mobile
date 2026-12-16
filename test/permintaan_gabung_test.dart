import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skillmatch1/pages/permintaan_gabung_page.dart';

void main() {
  final skenario = [
    ('Terima Join Tim', KeputusanGabung.terima),
    ('Tolak', KeputusanGabung.tolak),
    ('Kembali', null),
  ];

  for (final (aksi, keputusan) in skenario) {
    testWidgets('$aksi mengembalikan keputusan yang benar', (tester) async {
      KeputusanGabung? hasil;
      var selesai = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  hasil = await Navigator.of(context).push<KeputusanGabung>(
                    MaterialPageRoute(
                      builder: (_) => const PermintaanGabungPage(
                        permintaan: PermintaanGabung(
                          nama: 'Ayu',
                          skills: ['Flutter'],
                        ),
                      ),
                    ),
                  );
                  selesai = true;
                },
                child: const Text('Buka permintaan'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka permintaan'));
      await tester.pumpAndSettle();
      expect(find.text('Ayu'), findsOneWidget);
      expect(find.text('Flutter'), findsOneWidget);
      expect(selesai, isFalse);

      if (keputusan == null) {
        await tester.pageBack();
      } else {
        await tester.tap(find.text(aksi));
      }
      await tester.pumpAndSettle();

      expect(selesai, isTrue);
      expect(hasil, keputusan);
      expect(find.text('Buka permintaan'), findsOneWidget);
    });
  }
}
