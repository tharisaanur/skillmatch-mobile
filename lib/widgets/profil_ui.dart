import 'dart:typed_data';

import 'package:flutter/material.dart';

const profilBiru = Color(0xFF004AC6);
const profilGelap = Color(0xFF0F172A);
const profilAbu = Color(0xFF64748B);
const profilGaris = Color(0xFFE2E8F0);
const profilHint = Color(0xFF94A3B8);
const profilHijau = Color(0xFF047857);

class KartuProfil extends StatelessWidget {
  final Widget child;
  final double radius;
  final double padding;

  const KartuProfil({
    super.key,
    required this.child,
    this.radius = 16,
    this.padding = 14,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: profilGaris),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D000000),
          blurRadius: 2,
          offset: Offset(0, 1),
        ),
      ],
    ),
    child: child,
  );
}

class AvatarProfil extends StatelessWidget {
  final Uint8List? foto;
  final String? fotoUrl;
  final IconData ikonAksi;
  final VoidCallback? onTap;
  final String tooltip;

  const AvatarProfil({
    super.key,
    this.foto,
    this.fotoUrl,
    this.ikonAksi = Icons.edit_outlined,
    this.onTap,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final bytes = foto;
    final radius = BorderRadius.circular(12);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFDBEAFE), width: 2),
                borderRadius: radius,
                gradient: const LinearGradient(
                  colors: [Color(0xFFE8F1FE), Color(0xFFCFEFEA)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              alignment: Alignment.center,
              child: bytes != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(
                        bytes,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                        cacheWidth: 224,
                        errorBuilder: (_, _, _) => const _AvatarKosong(),
                      ),
                    )
                  : (fotoUrl != null && fotoUrl!.isNotEmpty)
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        fotoUrl!,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const _AvatarKosong(),
                        loadingBuilder: (context, child, progress) =>
                            progress == null
                                ? child
                                : const _AvatarKosong(),
                      ),
                    )
                  : const _AvatarKosong(),
            ),
            Positioned(
              right: -3,
              bottom: -3,
              child: Container(
                width: 21,
                height: 21,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: profilBiru,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Icon(ikonAksi, size: 10, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TombolProfil extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? ikon;
  final Color warna;
  final Color latar;
  final Color? garis;
  final double tinggi;

  const TombolProfil({
    super.key,
    required this.label,
    required this.onPressed,
    this.ikon,
    this.warna = profilBiru,
    this.latar = Colors.white,
    this.garis,
    this.tinggi = 34,
  });

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      backgroundColor: latar,
      foregroundColor: warna,
      disabledBackgroundColor: latar.withValues(alpha: 0.6),
      side: BorderSide(color: garis ?? warna),
      minimumSize: Size(0, tinggi),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (ikon != null) ...[Icon(ikon, size: 13), const SizedBox(width: 4)],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    ),
  );
}

class _AvatarKosong extends StatelessWidget {
  const _AvatarKosong();

  @override
  Widget build(BuildContext context) => const Icon(
    Icons.account_circle_outlined,
    size: 27,
    color: profilBiru,
  );
}
