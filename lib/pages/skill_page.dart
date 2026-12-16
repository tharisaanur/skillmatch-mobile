import 'package:flutter/material.dart';
import '../services/profil_service.dart';
import '../widgets/ui.dart';

class SkillPage extends StatefulWidget {
  final List<String> initial;
  final VoidCallback onSaved;
  final bool edit;
  final ValueChanged<List<String>>? onSelection;
  final Future<void> Function(List<String>)? onComplete;
  final VoidCallback? onCancel;
  const SkillPage({
    super.key,
    required this.initial,
    required this.onSaved,
    this.edit = false,
    this.onSelection,
    this.onComplete,
    this.onCancel,
  });
  @override
  State<SkillPage> createState() => _SkillPageState();
}

class _SkillPageState extends State<SkillPage> {
  final service = ProfilService();
  late final Set<String> selected = widget.initial.toSet();
  late final Set<String> custom = widget.initial.toSet();
  late Future<List<String>> catalog;
  bool loading = false;
  @override
  void initState() {
    super.initState();
    catalog = service.getSkills();
  }

  Future<void> tambah(List<String> options) async {
    String value = '';
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambahkan Keahlian'),
        content: TextField(
          autofocus: true,
          maxLength: 50,
          onChanged: (v) => value = v,
          decoration: const InputDecoration(hintText: 'Contoh: Desain Grafis'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, value.trim()),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
    if (!mounted || result == null || result.isEmpty) return;
    if (selected.length >= 30) {
      pesan(context, 'Maksimal 30 skill.');
      return;
    }
    final matches = [
      ...options,
      ...custom,
    ].where((s) => s.toLowerCase() == result.toLowerCase());
    final skill = matches.isEmpty ? result : matches.first;
    setState(() {
      if (!options.contains(skill)) custom.add(skill);
      selected.add(skill);
    });
  }

  Future<void> simpan() async {
    if (selected.length < 3) return;
    final onSelection = widget.onSelection;
    if (onSelection != null) {
      onSelection(selected.toList());
      return;
    }
    setState(() => loading = true);
    try {
      final onComplete = widget.onComplete;
      if (onComplete != null) {
        await onComplete(selected.toList());
      } else {
        await service.simpanSkills(selected.toList());
        if (mounted) widget.onSaved();
      }
    } catch (e) {
      if (mounted) pesan(context, 'Gagal menyimpan skill: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.edit ? 'Ubah keahlian' : 'Lengkapi profil'),
      leading: widget.edit
          ? null
          : IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, size: 19),
              tooltip: 'Keluar',
              onPressed: loading
                  ? null
                  : () async {
                      final onCancel = widget.onCancel;
                      if (onCancel != null) {
                        onCancel();
                        return;
                      }
                      try {
                        await service.supabase.auth.signOut();
                      } catch (_) {
                        if (context.mounted) pesan(context, 'Gagal keluar.');
                      }
                    },
            ),
    ),
    body: FutureBuilder<List<String>>(
      future: catalog,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done)
          return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Gagal mengambil daftar skill'),
                TextButton(
                  onPressed: () {
                    final skillFuture = service.getSkills();

                    setState(() {
                      catalog = skillFuture;
                    });
                  },
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          );
        }
        final options = snapshot.data!;
        return HalamanForm(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.edit) const Langkah(2),
              const SizedBox(height: 12),
              const Text(
                'Apa keahlianmu?',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: gelap,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Pilih minimal 3 skill agar rekomendasi proyek lebih sesuai denganmu.',
                style: TextStyle(color: abu, height: 1.5),
              ),
              const SizedBox(height: 20),
              const Text(
                'Desain & pengembangan',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children:
                    [
                      ...options,
                      ...custom.where((s) => !options.contains(s)),
                    ].map((s) {
                      final active = selected.contains(s);
                      return FilterChip(
                        label: Text(
                          s,
                          style: TextStyle(
                            color: active ? Colors.white : gelap,
                          ),
                        ),
                        selected: active,
                        showCheckmark: false,
                        selectedColor: hijau,
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(
                            color: active ? hijau : const Color(0xFFDCE4F0),
                          ),
                        ),
                        onSelected: loading
                            ? null
                            : (v) {
                                if (v && selected.length >= 30) {
                                  pesan(context, 'Maksimal 30 skill.');
                                  return;
                                }
                                setState(() {
                                  if (v) {
                                    selected.add(s);
                                  } else {
                                    selected.remove(s);
                                  }
                                });
                              },
                      );
                    }).toList(),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFC9F6EB),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      selected.length >= 3 ? Icons.check : Icons.info_outline,
                      color: hijau,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${selected.length} skill dipilih · ${selected.length >= 3 ? 'Bisa diubah nanti' : 'Minimal 3 skill'}',
                        style: const TextStyle(color: hijau, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: loading ? null : () => tambah(options),
                  icon: const Icon(Icons.add),
                  label: const Text('Tambahkan Keahlian'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: abu,
                    side: const BorderSide(color: Color(0xFFDCE4F0)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              const SizedBox(height: 30),
              TombolUtama(
                label: widget.edit ? 'Simpan Perubahan' : 'Simpan & Lanjutkan',
                loading: loading,
                onPressed: selected.length >= 3 ? simpan : null,
              ),
              const SizedBox(height: 16),
              const Text(
                'Skill kamu membantu tim saling melengkapi.',
                style: TextStyle(color: abu, fontSize: 12),
              ),
            ],
          ),
        );
      },
    ),
  );
}
