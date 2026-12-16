import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'pages/auth_gate.dart';
import 'pages/startup_page.dart';
import 'services/auth_service.dart';
import 'widgets/ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

Future<void> _siapkanAplikasi() async {
  // Isi dua nilai ini dari Connect / API Keys project Supabase kamu.
  const url = 'https://gwwbmbgomkqofxsaqymd.supabase.co';
  const key = 'sb_publishable_9Bd5-uNzJ5arEKMuWurkNg_Yy5d9W_0';
  if (url.startsWith('MASUKKAN') || key.startsWith('MASUKKAN')) {
    throw StateError('Isi Project URL dan Publishable Key di lib/main.dart.');
  }
  await Supabase.initialize(url: url, publishableKey: key);
  final prefs = await SharedPreferences.getInstance();
  // Hapus sesi pada cold start jika pengguna tidak memilih Ingat saya.
  if (prefs.getBool(AuthService.rememberKey) == false &&
      Supabase.instance.client.auth.currentSession != null) {
    await AuthService().logout();
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'SkillMatch',
    debugShowCheckedModeBanner: false,
    theme: temaSkillMatch(),
    home: const StartupPage(initialize: _siapkanAplikasi, child: AuthGate()),
  );
}
