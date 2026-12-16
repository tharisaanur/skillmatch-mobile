import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skillmatch1/pages/startup_page.dart';

void main() {
  for (final selesaiLebihDulu in [true, false]) {
    testWidgets(
      selesaiLebihDulu
          ? 'Inisialisasi cepat tetap menampilkan animasi logo'
          : 'Splash menunggu inisialisasi sebelum membuka login',
      (tester) async {
        final inisialisasi = Completer<void>();
        await tester.pumpWidget(
          MaterialApp(
            home: StartupPage(
              initialize: () => inisialisasi.future,
              child: const Scaffold(body: Text('Halaman login')),
            ),
          ),
        );
        expect(find.text('SkillMatch'), findsOneWidget);
        expect(find.text('Halaman login'), findsNothing);

        if (selesaiLebihDulu) {
          inisialisasi.complete();
          await tester.pump(const Duration(milliseconds: 250));
        } else {
          await tester.pump(const Duration(seconds: 2));
        }
        expect(find.text('SkillMatch'), findsOneWidget);
        expect(find.text('Halaman login'), findsNothing);

        if (!selesaiLebihDulu) inisialisasi.complete();
        await tester.pumpAndSettle();
        expect(find.text('Halaman login'), findsOneWidget);
        expect(find.text('SkillMatch'), findsNothing);
      },
    );
  }
}
