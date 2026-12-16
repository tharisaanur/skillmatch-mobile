import 'dart:typed_data';

class ProfilTambahan {
  final String universitas;
  final String? fotoUrl;
  final String? fotoPath;

  /// Bytes hanya dipakai sebagai pratinjau foto yang baru dipilih sebelum upload.
  final Uint8List? foto;

  const ProfilTambahan({
    this.universitas = '',
    this.fotoUrl,
    this.fotoPath,
    this.foto,
  });
}
