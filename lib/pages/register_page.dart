import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import '../widgets/ui.dart';

class RegisterPage extends StatefulWidget {
  final VoidCallback onLogin;
  final ValueChanged<String>? onIsiSkill;
  const RegisterPage({super.key, required this.onLogin, this.onIsiSkill});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final formKey = GlobalKey<FormState>();
  final nama = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController(),
      konfirmasi = TextEditingController();
  bool hide = true, hide2 = true, agree = false, loading = false;
  @override
  void dispose() {
    nama.dispose();
    email.dispose();
    password.dispose();
    konfirmasi.dispose();
    super.dispose();
  }

  Future<void> daftar() async {
    if (!formKey.currentState!.validate()) return;
    if (!agree) {
      pesan(context, 'Setujui ketentuan terlebih dahulu.');
      return;
    }
    setState(() => loading = true);
    try {
      final emailDaftar = email.text.trim().toLowerCase();
      final res = await AuthService().daftar(
        nama.text.trim(),
        emailDaftar,
        password.text,
      );
      if (!mounted) return;

      // Supabase dapat mengembalikan user tanpa session ketika konfirmasi email
      // aktif. Email yang sudah terdaftar dapat dikembalikan tanpa identities.
      if (res.user == null || res.user!.identities?.isEmpty == true) {
        pesan(context, 'Email sudah terdaftar. Silakan masuk atau gunakan email lain.');
        return;
      }

      final lanjutIsiSkill = widget.onIsiSkill;
      if (lanjutIsiSkill != null) {
        lanjutIsiSkill(emailDaftar);
      } else if (res.session == null) {
        pesan(
          context,
          'Akun dibuat. Konfirmasi email terlebih dahulu, lalu masuk.',
        );
        widget.onLogin();
      }
    } on AuthException catch (e) {
      if (mounted) pesan(context, AuthService.pesanAuth(e));
    } catch (_) {
      if (mounted) pesan(context, 'Registrasi gagal. Periksa koneksi.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Buat akun'),
      leading: IconButton(
        onPressed: loading ? null : widget.onLogin,
        icon: const Icon(Icons.arrow_back_ios_new, size: 19),
      ),
    ),
    body: HalamanForm(
      child: SingleChildScrollView(
        keyboardDismissBehavior:
            ScrollViewKeyboardDismissBehavior.onDrag,
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Langkah(1),
              const SizedBox(height: 12),
              const Text(
                'Mulai perjalananmu.',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: gelap,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Satu akun, banyak kesempatan kolaborasi.',
                style: TextStyle(color: abu, fontSize: 13),
              ),
              const SizedBox(height: 18),

              KolomInput(
                label: 'Nama lengkap',
                hint: 'Nama lengkap kamu',
                controller: nama,
                validator: (v) =>
                    (v ?? '').trim().isEmpty ||
                            (v ?? '').trim().length > 100
                        ? 'Nama harus 1–100 karakter'
                        : null,
              ),
              KolomInput(
                label: 'Email',
                hint: 'nama@email.com',
                controller: email,
                keyboard: TextInputType.emailAddress,
                validator: validEmail,
              ),
              KolomInput(
                label: 'Kata sandi',
                hint: 'Minimal 8 karakter',
                controller: password,
                obscure: hide,
                suffix: IconButton(
                  onPressed: () => setState(() => hide = !hide),
                  icon: Icon(
                    hide
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
                validator: (v) =>
                    (v ?? '').length < 8 ||
                            !RegExp(r'[a-zA-Z]').hasMatch(v ?? '') ||
                            !RegExp(r'[0-9]').hasMatch(v ?? '')
                        ? 'Minimal 8 karakter, huruf dan angka'
                        : null,
              ),
              KolomInput(
                label: 'Konfirmasi kata sandi',
                hint: 'Minimal 8 karakter',
                controller: konfirmasi,
                obscure: hide2,
                suffix: IconButton(
                  onPressed: () => setState(() => hide2 = !hide2),
                  icon: Icon(
                    hide2
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
                validator: (v) =>
                    v != password.text ? 'Kata sandi tidak sama' : null,
              ),

              const Text(
                'Gunakan kombinasi huruf dan angka.',
                style: TextStyle(color: abu, fontSize: 12),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: agree,
                onChanged: loading
                    ? null
                    : (v) => setState(() => agree = v ?? false),
                title: const Text(
                  'Saya menyetujui ketentuan penggunaan dan kebijakan privasi SkillMatch.',
                  style: TextStyle(color: abu, fontSize: 12),
                ),
              ),
              TombolUtama(
                label: 'Daftar & lanjutkan',
                loading: loading,
                onPressed: daftar,
              ),
              const SizedBox(height: 16),
              Center(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Sudah punya akun?',
                      style: TextStyle(color: abu),
                    ),
                    TextButton(
                      onPressed: loading ? null : widget.onLogin,
                      child: const Text('Masuk'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
