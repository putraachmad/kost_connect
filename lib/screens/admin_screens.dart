import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';

import '../api.dart';
import '../utils.dart';
import 'kamar_screens.dart';
import 'riwayat_notifikasi_screens.dart';

// =================================================================== KELOLA KAMAR
/// Fitur 8 & 10: Admin mengelola data kamar dan status ketersediaan.
class KelolaKamarScreen extends StatefulWidget {
  const KelolaKamarScreen({super.key});

  @override
  State<KelolaKamarScreen> createState() => _KelolaKamarScreenState();
}

class _KelolaKamarScreenState extends State<KelolaKamarScreen> {
  int _ver = 0;

  void _refresh() => setState(() => _ver++);

  Future<void> _openForm([Map? kamar]) async {
    final ok = await pushPage<bool>(context, KamarFormScreen(kamar: kamar));
    if (ok == true) _refresh();
  }

  Future<void> _ubahStatus(Map k) async {
    final pilih = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _StatusSheet(nomor: '${k['nomor_kamar']}', current: '${k['status_ketersediaan']}'),
    );
    if (pilih == null || pilih == k['status_ketersediaan']) return;
    try {
      await Api.patch('/kamar/${k['id_kamar']}/status', {'status_ketersediaan': pilih});
      if (mounted) snack(context, 'Status kamar diperbarui.');
      _refresh();
    } catch (e) {
      if (mounted) snack(context, e.toString(), error: true);
    }
  }

  Future<void> _hapus(Map k) async {
    if (!await confirm(context, 'Hapus kamar', 'Hapus kamar ${k['nomor_kamar']}? Tindakan ini tidak dapat dibatalkan.',
        danger: true, okLabel: 'Hapus')) {
      return;
    }
    try {
      await Api.delete('/kamar/${k['id_kamar']}');
      if (mounted) snack(context, 'Kamar dihapus.');
      _refresh();
    } catch (e) {
      if (mounted) snack(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Kamar'),
      ).animate().scale(delay: 500.ms, duration: 500.ms, curve: Curves.easeOutBack),
      body: Column(children: [
        const PageHeader(title: 'Kelola Kamar', subtitle: 'Data kamar dan status ketersediaan'),
        Expanded(
          child: AsyncBody(
            key: ValueKey(_ver),
            loader: () => Api.get('/kamar'),
            skeleton: const _AdminSkeleton(),
            builder: (context, data, reload) {
              final list = (data as List).cast<Map>();
              int c(String s) => list.where((k) => k['status_ketersediaan'] == s).length;
              return RefreshIndicator(
                onRefresh: reload,
                child: list.isEmpty
                    ? const EmptyState(icon: Icons.meeting_room_rounded, text: 'Belum ada kamar.\nTekan "Tambah Kamar" untuk memulai.')
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                        itemCount: list.length + 1,
                        itemBuilder: (_, i) {
                          if (i == 0) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Row(children: [
                                _Mini(label: 'Tersedia', value: c('tersedia'), color: statusColor('tersedia')),
                                const SizedBox(width: 10),
                                _Mini(label: 'Terisi', value: c('terisi'), color: statusColor('terisi')),
                                const SizedBox(width: 10),
                                _Mini(label: 'Perawatan', value: c('perawatan'), color: statusColor('perawatan')),
                              ]).enter(0),
                            );
                          }
                          final k = list[i - 1];
                          return KamarCard(
                            kamar: k,
                            onTap: () => pushPage(context, KamarDetailScreen(id: k['id_kamar'] as int)),
                            menu: PopupMenuButton<String>(
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              onSelected: (v) {
                                if (v == 'ubah') _openForm(k);
                                if (v == 'status') _ubahStatus(k);
                                if (v == 'hapus') _hapus(k);
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'ubah', child: ListTile(leading: Icon(Icons.edit_rounded), title: Text('Ubah data'))),
                                PopupMenuItem(value: 'status', child: ListTile(leading: Icon(Icons.toggle_on_rounded), title: Text('Ubah status'))),
                                PopupMenuItem(
                                    value: 'hapus',
                                    child: ListTile(leading: Icon(Icons.delete_rounded, color: Colors.red), title: Text('Hapus'))),
                              ],
                            ),
                          ).enter(i);
                        },
                      ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _Mini extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _Mini({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(18)),
        child: Column(children: [
          CountUp(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color)),
          Text(label, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

class _AdminSkeleton extends StatelessWidget {
  const _AdminSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: const [
        Row(children: [
          Expanded(child: Skeleton(h: 66, r: 18)),
          SizedBox(width: 10),
          Expanded(child: Skeleton(h: 66, r: 18)),
          SizedBox(width: 10),
          Expanded(child: Skeleton(h: 66, r: 18)),
        ]),
        SizedBox(height: 14),
        Skeleton(h: 270, r: 22),
      ],
    );
  }
}

class _StatusSheet extends StatelessWidget {
  final String nomor;
  final String current;
  const _StatusSheet({required this.nomor, required this.current});

  @override
  Widget build(BuildContext context) {
    const options = [
      ('tersedia', 'Tersedia', 'Kamar dapat dipesan penyewa'),
      ('terisi', 'Terisi', 'Kamar sedang ditempati'),
      ('perawatan', 'Perawatan', 'Kamar tidak dapat dipesan sementara'),
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(context).padding.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Status Kamar $nomor', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        for (var i = 0; i < options.length; i++)
          () {
            final (value, title, desc) = options[i];
            final color = statusColor(value);
            final selected = value == current;
            return GestureDetector(
              onTap: () => Navigator.pop(context, value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: selected ? color.withValues(alpha: 0.12) : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: selected ? color : Colors.grey.withValues(alpha: 0.3), width: selected ? 2 : 1),
                ),
                child: Row(children: [
                  Icon(statusIcon(value), color: color, size: 30),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text(desc, style: const TextStyle(fontSize: 12)),
                    ]),
                  ),
                  if (selected) Icon(Icons.check_circle_rounded, color: color),
                ]),
              ),
            ).enter(i);
          }(),
      ]),
    );
  }
}

// =================================================================== FORM KAMAR
/// Form tambah/ubah kamar (tipe, nomor, harga, fasilitas, foto).
class KamarFormScreen extends StatelessWidget {
  final Map? kamar;
  const KamarFormScreen({super.key, this.kamar});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(kamar == null ? 'Tambah Kamar' : 'Ubah Kamar')),
      body: AsyncBody(
        loader: () => Future.wait([Api.get('/kos-saya'), Api.get('/kategori'), Api.get('/fasilitas')]),
        builder: (context, data, reload) {
          final d = data as List;
          return _KamarForm(kos: d[0] as List, kategori: d[1] as List, fasilitas: d[2] as List, kamar: kamar);
        },
      ),
    );
  }
}

class _KamarForm extends StatefulWidget {
  final List kos, kategori, fasilitas;
  final Map? kamar;
  const _KamarForm({required this.kos, required this.kategori, required this.fasilitas, this.kamar});

  @override
  State<_KamarForm> createState() => _KamarFormState();
}

class _KamarFormState extends State<_KamarForm> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _nomor;
  late final TextEditingController _harga;
  late final TextEditingController _desk;
  int? _idKos;
  int? _idTipe;
  String _status = 'tersedia';
  final Set<int> _fas = {};
  final List<_PickedPhoto> _fotoBaru = [];
  late List<Map> _fotoLama;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final k = widget.kamar;
    _nomor = TextEditingController(text: '${k?['nomor_kamar'] ?? ''}');
    _harga = TextEditingController(text: k == null ? '' : toNum(k['harga_per_bulan']).round().toString());
    _desk = TextEditingController(text: '${k?['deskripsi'] ?? ''}');
    _idKos = k?['id_kos'] as int? ?? (widget.kos.length == 1 ? widget.kos.first['id_kos'] as int : null);
    _idTipe = k?['id_tipe'] as int?;
    _status = '${k?['status_ketersediaan'] ?? 'tersedia'}';
    _fotoLama = ((k?['foto'] as List?) ?? []).cast<Map>().toList();
    for (final f in ((k?['fasilitas'] as List?) ?? []).cast<Map>()) {
      _fas.add(f['id_fasilitas'] as int);
    }
  }

  @override
  void dispose() {
    _nomor.dispose();
    _harga.dispose();
    _desk.dispose();
    super.dispose();
  }

  Future<void> _pilihFoto() async {
    final picked = await ImagePicker().pickMultiImage(imageQuality: 80);
    if (picked.isNotEmpty) {
      final photos = await Future.wait(picked.map((file) async => _PickedPhoto(file, await file.readAsBytes())));
      if (mounted) setState(() => _fotoBaru.addAll(photos));
    }
  }

  Future<void> _hapusFotoLama(Map f) async {
    if (!await confirm(context, 'Hapus foto', 'Hapus foto ini dari kamar?', danger: true, okLabel: 'Hapus')) return;
    try {
      await Api.delete('/foto/${f['id_foto']}');
      setState(() => _fotoLama.remove(f));
    } catch (e) {
      if (mounted) snack(context, e.toString(), error: true);
    }
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final nav = Navigator.of(context);
    final fields = <String, String>{
      'id_kos': '$_idKos',
      'id_tipe': '$_idTipe',
      'nomor_kamar': _nomor.text.trim(),
      'harga_per_bulan': _harga.text.trim(),
      'deskripsi': _desk.text.trim(),
      'status_ketersediaan': _status,
    };
    var i = 0;
    for (final id in _fas) {
      fields['fasilitas[$i]'] = '$id';
      i++;
    }
    try {
      if (widget.kamar == null) {
        await Api.multipart('/kamar', fields, _fotoBaru.map((photo) => photo.file).toList());
      } else {
        await Api.multipart(
          '/kamar/${widget.kamar!['id_kamar']}',
          fields,
          _fotoBaru.map((photo) => photo.file).toList(),
          method: 'PUT',
        );
      }
      nav.pop(true);
    } catch (e) {
      if (mounted) snack(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tipeItems = <DropdownMenuItem<int>>[
      for (final k in widget.kategori)
        for (final t in (k['tipe'] as List).cast<Map>())
          DropdownMenuItem(
            value: t['id_tipe'] as int,
            child: Text('${k['nama_kategori']} • ${t['nama_tipe']} (${t['ukuran'] ?? '-'})', overflow: TextOverflow.ellipsis),
          ),
    ];

    return Form(
      key: _form,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
        const SectionTitle('Informasi dasar'),
        AppCard(
          child: Column(children: [
            if (widget.kos.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text('Anda belum memiliki data kos.', style: TextStyle(color: Colors.red)),
              ),
            DropdownButtonFormField<int>(
              initialValue: _idKos,
              decoration: fieldDec(context, 'Kos', icon: Icons.apartment_rounded),
              items: [for (final k in widget.kos) DropdownMenuItem(value: k['id_kos'] as int, child: Text('${k['nama_kos']}'))],
              onChanged: (v) => setState(() => _idKos = v),
              validator: (v) => v == null ? 'Pilih kos' : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: _idTipe,
              isExpanded: true,
              decoration: fieldDec(context, 'Kategori dan tipe', icon: Icons.category_rounded),
              items: tipeItems,
              onChanged: (v) => setState(() => _idTipe = v),
              validator: (v) => v == null ? 'Pilih tipe kamar' : null,
            ),
            if (tipeItems.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Tambahkan kategori dan tipe terlebih dahulu.', style: TextStyle(fontSize: 12, color: cs.error)),
              ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _nomor,
              decoration: fieldDec(context, 'Nomor / kode kamar', icon: Icons.tag_rounded),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Nomor kamar wajib diisi' : (v.trim().length > 10 ? 'Maksimal 10 karakter' : null),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _harga,
              keyboardType: TextInputType.number,
              decoration: fieldDec(context, 'Harga per bulan (Rp)', icon: Icons.payments_rounded),
              validator: (v) => (num.tryParse(v ?? '') == null) ? 'Masukkan harga berupa angka' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _desk,
              maxLines: 3,
              decoration: fieldDec(context, 'Deskripsi', icon: Icons.notes_rounded),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: fieldDec(context, 'Status ketersediaan', icon: Icons.toggle_on_rounded),
              items: const [
                DropdownMenuItem(value: 'tersedia', child: Text('Tersedia')),
                DropdownMenuItem(value: 'terisi', child: Text('Terisi')),
                DropdownMenuItem(value: 'perawatan', child: Text('Perawatan')),
              ],
              onChanged: (v) => setState(() => _status = v ?? 'tersedia'),
            ),
          ]),
        ).enter(0),
        const SectionTitle('Fasilitas'),
        AppCard(
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final f in widget.fasilitas.cast<Map>())
              FilterChip(
                avatar: Icon(facilityIcon('${f['nama_fasilitas']}'), size: 16),
                label: Text('${f['nama_fasilitas']}'),
                selected: _fas.contains(f['id_fasilitas']),
                onSelected: (s) => setState(() {
                  if (s) {
                    _fas.add(f['id_fasilitas'] as int);
                  } else {
                    _fas.remove(f['id_fasilitas']);
                  }
                }),
              ),
          ]),
        ).enter(1),
        SectionTitle('Foto kamar',
            trailing: TextButton.icon(
                onPressed: _pilihFoto, icon: const Icon(Icons.add_photo_alternate_rounded), label: const Text('Tambah'))),
        AppCard(
          child: (_fotoLama.isEmpty && _fotoBaru.isEmpty)
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: Text('Belum ada foto. Foto pertama otomatis menjadi foto utama.',
                        textAlign: TextAlign.center, style: TextStyle(color: cs.onSurface.withValues(alpha: 0.5))),
                  ),
                )
              : SizedBox(
                  height: 104,
                  child: ListView(scrollDirection: Axis.horizontal, children: [
                    for (final f in _fotoLama)
                      _Thumb(utama: f['is_utama'] == true, onRemove: () => _hapusFotoLama(f), child: NetImage(f['url'], width: 104, height: 104)),
                    for (final f in _fotoBaru)
                      _Thumb(
                          utama: false,
                          onRemove: () => setState(() => _fotoBaru.remove(f)),
                          child: Image.memory(f.bytes, width: 104, height: 104, fit: BoxFit.cover)),
                  ]),
                ),
        ).enter(2),
        const SizedBox(height: 10),
        GradientButton(label: 'Simpan Kamar', icon: Icons.save_rounded, loading: _busy, onPressed: _simpan).enter(3),
      ]),
    );
  }
}

class _PickedPhoto {
  final XFile file;
  final Uint8List bytes;

  const _PickedPhoto(this.file, this.bytes);
}

class _Thumb extends StatelessWidget {
  final Widget child;
  final bool utama;
  final VoidCallback onRemove;
  const _Thumb({required this.child, required this.utama, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Stack(children: [
        ClipRRect(borderRadius: BorderRadius.circular(16), child: child),
        if (utama)
          Positioned(
            left: 6,
            bottom: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
              child: const Text('Utama', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
            ),
          ),
        Positioned(
          right: 4,
          top: 4,
          child: InkWell(
            onTap: onRemove,
            child: const CircleAvatar(radius: 12, backgroundColor: Colors.black54, child: Icon(Icons.close_rounded, size: 15, color: Colors.white)),
          ),
        ),
      ]),
    ).animate().fadeIn().scaleXY(begin: 0.8, end: 1, curve: Curves.easeOutBack);
  }
}

// =================================================================== PESANAN MASUK
/// Fitur 9: daftar pemesanan masuk; Admin menerima atau menolak.
class PesananMasukScreen extends StatefulWidget {
  const PesananMasukScreen({super.key});

  @override
  State<PesananMasukScreen> createState() => _PesananMasukScreenState();
}

class _PesananMasukScreenState extends State<PesananMasukScreen> {
  int _ver = 0;
  final Set<int> _gone = {};

  Future<void> _terima(Map p) async {
    if (!await confirm(context, 'Terima pemesanan',
        'Terima pemesanan kamar ${p['kamar']?['nomor_kamar']}? Status kamar akan menjadi Terisi.', okLabel: 'Terima')) {
      return;
    }
    try {
      await Api.post('/pemesanan/${p['id_pemesanan']}/terima');
      if (!mounted) return;
      setState(() => _gone.add(p['id_pemesanan'] as int));
      snack(context, 'Pemesanan diterima. Notifikasi dikirim ke penyewa.');
    } catch (e) {
      if (mounted) snack(context, e.toString(), error: true);
    }
  }

  Future<void> _tolak(Map p) async {
    final r = await formDialog(context, 'Tolak pemesanan', const [
      FieldSpec('alasan_penolakan', 'Alasan penolakan', required: true, lines: 3),
    ]);
    if (r == null) return;
    try {
      await Api.post('/pemesanan/${p['id_pemesanan']}/tolak', {'alasan_penolakan': r['alasan_penolakan']});
      if (!mounted) return;
      setState(() => _gone.add(p['id_pemesanan'] as int));
      snack(context, 'Pemesanan ditolak. Notifikasi dikirim ke penyewa.');
    } catch (e) {
      if (mounted) snack(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [
        const PageHeader(title: 'Pemesanan Masuk', subtitle: 'Terima atau tolak pengajuan penyewa'),
        Expanded(
          child: AsyncBody(
            key: ValueKey(_ver),
            loader: () async {
              final r = await Api.get('/pemesanan', query: {'status': 'menunggu'});
              _gone.clear();
              return r;
            },
            builder: (context, data, reload) {
              final list = (data as List).cast<Map>();
              final visible = list.where((p) => !_gone.contains(p['id_pemesanan'])).length;
              return RefreshIndicator(
                onRefresh: () async {
                  setState(() => _ver++);
                },
                child: (list.isEmpty || visible == 0)
                    ? const EmptyState(icon: Icons.inbox_rounded, text: 'Tidak ada pemesanan yang menunggu.')
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: list.length,
                        itemBuilder: (_, i) {
                          final p = list[i];
                          return Collapsible(
                            collapsed: _gone.contains(p['id_pemesanan']),
                            child: PemesananCard(
                              p: p,
                              showPenyewa: true,
                              actions: Row(children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _tolak(p),
                                    icon: const Icon(Icons.close_rounded),
                                    label: const Text('Tolak'),
                                    style: OutlinedButton.styleFrom(
                                        foregroundColor: const Color(0xFFDC2626), side: const BorderSide(color: Color(0xFFDC2626))),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: () => _terima(p),
                                    icon: const Icon(Icons.check_rounded),
                                    label: const Text('Terima'),
                                  ),
                                ),
                              ]),
                            ).enter(i),
                          );
                        },
                      ),
              );
            },
          ),
        ),
      ]),
    );
  }
}
