import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/profil.dart';
import '../services/profil_service.dart';
import '../services/auth_service.dart';
import '../widgets/ui.dart';
import 'login_page.dart';
import 'register_page.dart';
import 'skill_page.dart';
import 'home_page.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final auth = Supabase.instance.client.auth;
  StreamSubscription<AuthState>? subscription;
  String? userId;
  Future<Profil>? future;
  bool register = false;
  bool isiSkillSetelahDaftar = false;
  String? emailPendaftaran;

  @override
  void initState() {
    super.initState();
    userId = auth.currentSession?.user.id;
    if (userId != null) future = _muatProfil();
    subscription = auth.onAuthStateChange.listen(
      (event) {
        final id = event.session?.user.id;
        if (!mounted || id == userId) return;
        setState(() {
          userId = id;
          register = false;
          future = id == null ? null : _muatProfil();
        });
      },
      onError: (Object error) {
        if (mounted) pesan(context, 'Sesi bermasalah. Periksa koneksi.');
      },
    );
  }

  Future<Profil> _muatProfil() async {
    // Untuk pendaftaran dengan konfirmasi email aktif, keahlian dipilih
    // sebelum login dan disimpan sementara. Terapkan setelah email yang sama
    // berhasil masuk.
    final profilService = ProfilService();
    // Pastikan baris profiles tersedia sebelum RPC simpan_skill dijalankan.
    // Ini penting untuk akun lama yang dibuat sebelum trigger profil tersedia.
    await profilService.pastikanProfilAda();
    await AuthService().terapkanKeahlianTertunda();
    return profilService.getProfil();
  }

  @override
  void dispose() {
    subscription?.cancel();
    super.dispose();
  }

  void mulaiIsiSkill(String email) {
    setState(() {
      emailPendaftaran = email.trim().toLowerCase();
      isiSkillSetelahDaftar = true;
      register = false;
    });
  }


  Future<void> _batalkanIsiSkillPendaftaran() async {
    final adaSesiAktif = auth.currentUser != null;
    if (adaSesiAktif) {
      try {
        await AuthService().logout();
      } catch (_) {
        if (mounted) pesan(context, 'Gagal kembali ke halaman login.');
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      userId = null;
      future = null;
      isiSkillSetelahDaftar = false;
      // Akun yang sudah dibuat diarahkan ke Login; pengguna yang belum
      // mengonfirmasi email dapat kembali ke formulir registrasi.
      register = !adaSesiAktif;
    });
  }

  Future<void> _selesaiIsiSkillPendaftaran(List<String> skills) async {
    try {
      final user = auth.currentUser;
      if (user != null) {
        // Bila konfirmasi email tidak diwajibkan, simpan ke database sekarang,
        // lalu keluarkan pengguna agar tahap berikutnya adalah halaman login.
        await ProfilService().simpanSkills(skills);
        await AuthService().logout();
        if (!mounted) return;
        setState(() {
          userId = null;
          future = null;
          isiSkillSetelahDaftar = false;
          register = false;
        });
        pesan(context, 'Keahlian berhasil disimpan. Silakan masuk ke SkillMatch.');
        return;
      }

      final email = emailPendaftaran;
      if (email == null || email.isEmpty) {
        throw StateError('Email pendaftaran tidak ditemukan.');
      }
      // Bila konfirmasi email aktif, sesi belum tersedia. Simpan pilihan secara
      // lokal dan pindahkan ke tabel user_skills setelah pengguna login.
      await AuthService().simpanKeahlianTertunda(email, skills);
      if (!mounted) return;
      setState(() {
        isiSkillSetelahDaftar = false;
        register = false;
      });
      pesan(
        context,
        'Keahlian tersimpan. Konfirmasi email, lalu masuk dengan alamat email yang sama.',
      );
    } on AuthException catch (error) {
      if (mounted) pesan(context, AuthService.pesanAuth(error));
    } catch (error) {
      debugPrint('Penyimpanan keahlian pendaftaran gagal: $error');
      if (mounted) pesan(context, 'Keahlian belum berhasil disimpan. Coba lagi.');
    }
  }

  void refresh() {
    if (!mounted) return;
    final profilFuture = _muatProfil();
    setState(() {
      future = profilFuture;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Tahap ini sengaja didahulukan dari pemeriksaan sesi agar pengguna yang
    // baru mendaftar selalu memilih skill sebelum diarahkan ke halaman login.
    if (isiSkillSetelahDaftar) {
      return SkillPage(
        initial: const [],
        onSaved: () {},
        onComplete: _selesaiIsiSkillPendaftaran,
        onCancel: _batalkanIsiSkillPendaftaran,
      );
    }

    if (userId == null) {
      return register
          ? RegisterPage(
              onLogin: () => setState(() => register = false),
              onIsiSkill: mulaiIsiSkill,
            )
          : LoginPage(onDaftar: () => setState(() => register = true));
    }

    return FutureBuilder<Profil>(
      key: ValueKey(userId),
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done &&
            !snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Gagal memuat profil. Jalankan SQL pemulihan profil di folder supabase, lalu pilih Coba lagi.',
                      ),
                      Text('${snapshot.error}'),
                      TextButton(
                        onPressed: refresh,
                        child: const Text('Coba lagi'),
                      ),
                      TextButton(
                        onPressed: () async {
                          try {
                            await AuthService().logout();
                          } catch (_) {
                            if (context.mounted) {
                              pesan(context, 'Gagal keluar.');
                            }
                          }
                        },
                        child: const Text('Keluar'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        final profil = snapshot.data!;
        if (profil.skills.length < 3) {
          return SkillPage(initial: profil.skills, onSaved: refresh);
        }
        return HomePage(
          profil: profil,
          onProfileUpdated: (profilBaru) {
            if (profilBaru.id == userId) {
              setState(() => future = Future.value(profilBaru));
            }
          },
        );
      },
    );
  }
}
