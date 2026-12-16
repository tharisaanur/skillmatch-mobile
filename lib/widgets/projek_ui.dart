import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const projekBiru = Color(0xFF004AC6);
const projekHijau = Color(0xFF007B6E);
const projekLatar = Color(0xFFF5F7FB);
const projekTeks = Color(0xFF111827);
const projekAbu = Color(0xFF64748B);
const projekGaris = Color(0xFFE2E8F0);

TextStyle teksProjek(
  double ukuran, {
  FontWeight bobot = FontWeight.w400,
  Color warna = projekTeks,
  double? tinggi,
}) => GoogleFonts.plusJakartaSans(
  fontSize: ukuran,
  fontWeight: bobot,
  color: warna,
  height: tinggi,
);

ButtonStyle tombolProjek(double tinggi, {double radius = 16}) =>
    ElevatedButton.styleFrom(
      minimumSize: Size(0, tinggi),
      backgroundColor: projekBiru,
      foregroundColor: Colors.white,
      elevation: 0,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: teksProjek(14, bobot: FontWeight.w600),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      ),
    );
