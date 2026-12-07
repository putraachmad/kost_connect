import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../api.dart';
import '../utils.dart';

/// Fitur 3: User melihat, Admin mengelola kategori dan tipe kamar (master data).
class KategoriScreen extends StatefulWidget {
  final bool isAdmin;
  const KategoriScreen({super.key, required this.isAdmin});

  @override
  State<KategoriScreen> createState() => _KategoriScreenState();
}

class _KategoriScreenState extends State<KategoriScreen> {
  int _ver = 0;

  void _refresh() => setState(() => _ver++);

  Future<void> _run(Future<dynamic> Function() action, String okMsg) async {
    try {
      await action();
      if (mounted) snack(context, okMsg);
      _refresh();
    } catch (e) {
      if (mounted) snack(context, e.toString(), error: true);
    }
  }

  Future<void> _formKategori([Map? k]) async {
    final r = await formDialog(context, k == null ? 'Tambah Kategori' : 'Ubah Kategori', [
      FieldSpec('nama_kategori', 'Nama kategori', initial: '${k?['nama_kategori'] ?? ''}', required: true),
      FieldSpec('deskripsi', 'Deskripsi', initial: '${k?['deskripsi'] ?? ''}', lines: 2),
    ]);
    if (r == null) return;
    await _run(
      () => k == null ? Api.post('/kategori', r) : Api.put('/kategori/${k['id_kategori']}', r),
      'Kategori disimpan.',
    );
  }

  Future<void> _formTipe(Map kategori, [Map? t]) async {
    final r = await formDialog(context, t == null ? 'Tambah Tipe' : 'Ubah Tipe', [
      FieldSpec('nama_tipe', 'Nama tipe', initial: '${t?['nama_tipe'] ?? ''}', required: true),
      FieldSpec('ukuran', 'Ukuran (mis. 3x4 m)', initial: '${t?['ukuran'] ?? ''}'),
      FieldSpec('deskripsi', 'Deskripsi', initial: '${t?['deskripsi'] ?? ''}', lines: 2),
    ]);
    if (r == null) return;
    final body = {...r, 'id_kategori': kategori['id_kategori']};
    await _run(
      () => t == null ? Api.post('/tipe', body) : Api.put('/tipe/${t['id_tipe']}', body),
      'Tipe disimpan.',
    );
  }

  Future<void> _hapusKategori(Map k) async {
    if (!await confirm(context, 'Hapus kategori', 'Hapus kategori ${k['nama_kategori']}?', danger: true, okLabel: 'Hapus')) return;
    await _run(() => Api.delete('/kategori/${k['id_kategori']}'), 'Kategori dihapus.');
  }

  Future<void> _hapusTipe(Map t) async {
    if (!await confirm(context, 'Hapus tipe', 'Hapus tipe ${t['nama_tipe']}?', danger: true, okLabel: 'Hapus')) return;
    await _run(() => Api.delete('/tipe/${t['id_tipe']}'), 'Tipe dihapus.');
  }

  @override
  Widget build(BuildContext context) {
    final admin = widget.isAdmin;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(admin ? 'Kelola Kategori dan Tipe' : 'Kategori dan Tipe Kamar')),
      floatingActionButton: admin
          ? FloatingActionButton.extended(
              onPressed: () => _formKategori(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Kategori'),
            ).animate().scale(delay: 400.ms, curve: Curves.easeOutBack)
          : null,
      body: AsyncBody(
        key: ValueKey(_ver),
        loader: () => Api.get('/kategori'),
        builder: (context, data, reload) {
          final list = (data as List).cast<Map>();
          return RefreshIndicator(
            onRefresh: reload,
            child: list.isEmpty
                ? const EmptyState(icon: Icons.category_rounded, text: 'Belum ada kategori kamar.')
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final k = list[i];
                      final tipe = (k['tipe'] as List).cast<Map>();
                      return AppCard(
                        padding: null,
                        child: Theme(
                          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            initiallyExpanded: i == 0,
                            tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                            leading: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: i.isEven ? kGradient : kGradientTeal),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.layers_rounded, color: Colors.white),
                            ),
                            title: Text('${k['nama_kategori']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: Text(
                              (k['deskripsi'] ?? '').toString().isEmpty ? '${tipe.length} tipe' : '${k['deskripsi']}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6)),
                            ),
                            children: [
                              if (tipe.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text('Belum ada tipe.', style: TextStyle(color: cs.onSurface.withValues(alpha: 0.5))),
                                ),
                              for (var j = 0; j < tipe.length; j++)
                                Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
                                  decoration: BoxDecoration(
                                    color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(children: [
                                    const Icon(Icons.straighten_rounded, size: 20, color: kPrimary),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                        Text('${tipe[j]['nama_tipe']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                                        Text(
                                          [
                                            if ((tipe[j]['ukuran'] ?? '').toString().isNotEmpty) '${tipe[j]['ukuran']}',
                                            if ((tipe[j]['deskripsi'] ?? '').toString().isNotEmpty) '${tipe[j]['deskripsi']}',
                                          ].join(' • '),
                                          style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6)),
                                        ),
                                      ]),
                                    ),
                                    if (admin)
                                      PopupMenuButton<String>(
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                        onSelected: (v) => v == 'ubah' ? _formTipe(k, tipe[j]) : _hapusTipe(tipe[j]),
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(value: 'ubah', child: Text('Ubah')),
                                          PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                                        ],
                                      ),
                                  ]),
                                ).enter(j),
                              if (admin)
                                Wrap(spacing: 4, children: [
                                  TextButton.icon(
                                      onPressed: () => _formTipe(k), icon: const Icon(Icons.add_rounded), label: const Text('Tipe')),
                                  TextButton.icon(
                                      onPressed: () => _formKategori(k), icon: const Icon(Icons.edit_rounded), label: const Text('Ubah')),
                                  TextButton.icon(
                                    onPressed: () => _hapusKategori(k),
                                    icon: const Icon(Icons.delete_rounded),
                                    label: const Text('Hapus'),
                                    style: TextButton.styleFrom(foregroundColor: const Color(0xFFDC2626)),
                                  ),
                                ]),
                            ],
                          ),
                        ),
                      ).enter(i);
                    },
                  ),
          );
        },
      ),
    );
  }
}
