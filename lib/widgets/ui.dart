import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const biru = Color(0xFF315CFD);
const gelap = Color(0xFF172443);
const abu = Color(0xFF66758F);
const latar = Color(0xFFF5F7FF);
const hijau = Color(0xFF008C72);

ThemeData temaSkillMatch() => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: biru),
  scaffoldBackgroundColor: latar,
  textTheme: GoogleFonts.interTextTheme().apply(bodyColor: gelap, displayColor: gelap),
  cardTheme: CardThemeData(
    color: Colors.white,
    elevation: 0,
    margin: const EdgeInsets.symmetric(vertical: 7),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: Color(0xFFE8ECF7)),
    ),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: const Color(0xFFEEF2FF),
    side: BorderSide.none,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    labelStyle: const TextStyle(color: biru, fontWeight: FontWeight.w600, fontSize: 12),
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
  ),
  appBarTheme: AppBarTheme(
    backgroundColor: latar,
    foregroundColor: gelap,
    elevation: 0,
    centerTitle: true,
    titleTextStyle: GoogleFonts.inter(
      color: gelap,
      fontSize: 16,
      fontWeight: FontWeight.w600,
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    hintStyle: const TextStyle(color: abu, fontSize: 13),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFDCE4F0)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFDCE4F0)),
    ),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: biru,
      foregroundColor: Colors.white,
      elevation: 0,
      minimumSize: const Size(0, 49),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  ),
);

class TombolUtama extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  const TombolUtama({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: ElevatedButton(
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(label),
    ),
  );
}

class KolomInput extends StatelessWidget {
  final String label, hint;
  final TextEditingController controller;
  final bool obscure;
  final Widget? suffix;
  final TextInputType? keyboard;
  final String? Function(String?)? validator;
  const KolomInput({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.obscure = false,
    this.suffix,
    this.keyboard,
    this.validator,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w500, color: gelap),
        ),
        const SizedBox(height: 9),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboard,
          validator: validator,
          decoration: InputDecoration(hintText: hint, suffixIcon: suffix),
        ),
      ],
    ),
  );
}

class HalamanForm extends StatelessWidget {
  final Widget child;
  const HalamanForm({super.key, required this.child});
  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 480,
              minHeight: (constraints.maxHeight - 32)
                  .clamp(0.0, double.infinity)
                  .toDouble(),
            ),
            child: IntrinsicHeight(child: child),
          ),
        ),
      ),
    ),
  );
}

String? validEmail(String? value) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value?.trim() ?? '')
    ? null
    : 'Email tidak valid';
void pesan(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

class Langkah extends StatelessWidget {
  final int step;
  const Langkah(this.step, {super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: List.generate(
          2,
          (i) => Expanded(
            child: Container(
              height: 4,
              margin: EdgeInsets.only(right: i == 0 ? 6 : 0),
              decoration: BoxDecoration(
                color: i < step ? biru : const Color(0xFFDCE4F0),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Text(
        'LANGKAH $step DARI 2',
        style: const TextStyle(color: hijau, fontSize: 11),
      ),
    ],
  );
}
