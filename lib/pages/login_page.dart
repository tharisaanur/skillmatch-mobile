import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import '../widgets/ui.dart';

class LoginPage extends StatefulWidget {
  final VoidCallback onDaftar;

  const LoginPage({super.key, required this.onDaftar});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final formKey = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();

  bool hide = true, remember = true, loading = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> masuk() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      await AuthService().login(email.text.trim(), password.text, remember);
      // AuthGate otomatis membuka halaman yang sesuai.
    } on AuthException catch (e) {
      if (mounted) pesan(context, AuthService.pesanAuth(e));
    } catch (_) {
      if (mounted) {
        pesan(context, 'Gagal masuk. Periksa koneksi internet.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: HalamanForm(
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 48),

            // LOGO SKILLMATCH
            Center(
              child: Image.asset(
                'assets/images/logo.png',
                width: 150,
                height: 150,
                fit: BoxFit.contain,
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'Selamat datang!',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: gelap,
              ),
            ),

            const SizedBox(height: 7),

            const Text(
              'Cari rekan tim dan projek sesuai keahlianmu.',
              style: TextStyle(color: abu, fontSize: 13),
            ),

            const SizedBox(height: 20),

            KolomInput(
              label: 'Email',
              hint: 'nama@email.com',
              controller: email,
              keyboard: TextInputType.emailAddress,
              validator: validEmail,
            ),

            KolomInput(
              label: 'Kata sandi',
              hint: 'Masukkan kata sandi',
              controller: password,
              obscure: hide,
              validator: (v) =>
                  (v ?? '').isEmpty ? 'Masukkan kata sandi' : null,
              suffix: IconButton(
                icon: Icon(
                  hide
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () => setState(() => hide = !hide),
              ),
            ),

            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: remember,
                      onChanged: loading
                          ? null
                          : (v) => setState(() => remember = v ?? true),
                    ),
                    const Text(
                      'Ingat saya',
                      style: TextStyle(fontSize: 12, color: abu),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 12),

            TombolUtama(label: 'Masuk', loading: loading, onPressed: masuk),

            const Spacer(),
            const SizedBox(height: 24),

            Center(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Belum punya akun?', style: TextStyle(color: abu)),
                  TextButton(
                    onPressed: loading ? null : widget.onDaftar,
                    child: const Text('Daftar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
