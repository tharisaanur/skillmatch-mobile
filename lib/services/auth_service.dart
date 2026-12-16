import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final supabase = Supabase.instance.client;
  static const rememberKey = 'skillmatch_remember';
  static const pendingSkillsKey = 'skillmatch_pending_signup_skills_v1';

  Future<AuthResponse> login(
    String email,
    String password,
    bool remember,
  ) async {
    final response = await supabase.auth.signInWithPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(rememberKey, remember);
    return response;
  }

  Future<AuthResponse> daftar(
    String nama,
    String email,
    String password,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(rememberKey, true);
    return supabase.auth.signUp(
      email: email.trim().toLowerCase(),
      password: password,
      data: {'nama_lengkap': nama.trim()},
    );
  }

  /// Menyimpan keahlian sementara untuk pendaftaran yang masih menunggu
  /// konfirmasi email. Keahlian akan dipindahkan ke akun setelah login pertama.
  Future<void> simpanKeahlianTertunda(
    String email,
    List<String> skills,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final data = jsonEncode({
      'email': email.trim().toLowerCase(),
      'skills': skills,
    });
    final tersimpan = await prefs.setString(pendingSkillsKey, data);
    if (!tersimpan) {
      throw StateError('Keahlian sementara tidak dapat disimpan pada perangkat.');
    }
  }

  /// Menerapkan keahlian sementara hanya untuk akun dengan email yang sama.
  /// Data lokal dihapus setelah RPC Supabase berhasil.
  Future<void> terapkanKeahlianTertunda() async {
    final emailAktif = supabase.auth.currentUser?.email?.trim().toLowerCase();
    if (emailAktif == null || emailAktif.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(pendingSkillsKey);
    if (raw == null) return;

    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final emailTertunda = (data['email'] as String?)?.trim().toLowerCase();
      if (emailTertunda != emailAktif) return;

      final skills = (data['skills'] as List<dynamic>).cast<String>();
      await supabase.rpc('simpan_skill', params: {'p_skills': skills});
      await prefs.remove(pendingSkillsKey);
    } on FormatException {
      await prefs.remove(pendingSkillsKey);
    } on TypeError {
      await prefs.remove(pendingSkillsKey);
    }
  }

  static String pesanAuth(AuthException error) {
    final pesan = error.message.toLowerCase();
    if (pesan.contains('invalid login credentials') ||
        pesan.contains('invalid_credentials')) {
      return 'Email atau kata sandi tidak sesuai, email belum dikonfirmasi, atau aplikasi tersambung ke project Supabase yang berbeda.';
    }
    if (pesan.contains('email not confirmed') ||
        pesan.contains('email_not_confirmed')) {
      return 'Email belum dikonfirmasi. Buka tautan konfirmasi yang dikirim ke email terlebih dahulu.';
    }
    if (pesan.contains('user already registered') ||
        pesan.contains('already registered')) {
      return 'Email sudah terdaftar. Silakan masuk menggunakan akun tersebut.';
    }
    if (pesan.contains('password should be') ||
        pesan.contains('weak_password')) {
      return 'Kata sandi belum memenuhi ketentuan keamanan Supabase.';
    }
    return error.message.isEmpty ? 'Autentikasi gagal. Coba lagi.' : error.message;
  }

  Future<void> logout() => supabase.auth.signOut(scope: SignOutScope.local);
}
