import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skillmatch1/models/profil.dart';
import 'package:skillmatch1/pages/login_page.dart';
import 'package:skillmatch1/pages/register_page.dart';
import 'package:skillmatch1/widgets/ui.dart';

void main() {
  test('Model profil membaca data database', () {
    final profil = Profil.fromJson({
      'id': 'user-1', 'nama_lengkap': 'Mahasiswa',
      'program_studi': 'Sistem Informasi', 'semester': 5,
      'tersedia': true,
    }, ['Flutter', 'Figma', 'SQL']);
    expect(profil.namaLengkap, 'Mahasiswa');
    expect(profil.skills.length, 3);
  });

  testWidgets('Login menampilkan form dan tombol daftar', (tester) async {
    var bukaDaftar = false;
    await tester.pumpWidget(MaterialApp(
      theme: temaSkillMatch(),
      home: LoginPage(onDaftar: () => bukaDaftar = true),
    ));
    expect(find.text('Selamat datang!'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    await tester.ensureVisible(find.text('Daftar'));
    await tester.tap(find.text('Daftar'));
    expect(bukaDaftar, isTrue);
  });

  testWidgets('Registrasi memiliki empat input', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: temaSkillMatch(),
      home: RegisterPage(onLogin: () {}),
    ));
    expect(find.text('Mulai perjalananmu.'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(4));
  });
}
