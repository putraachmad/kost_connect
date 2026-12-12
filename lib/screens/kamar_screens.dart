import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../auth_provider.dart';
import '../utils.dart';
import 'kategori_screen.dart';

// =================================================================== DAFTAR KAMAR
/// Fitur 4 & 5: daftar kamar (foto, harga), pencarian, dan filter. (User)
class KamarListScreen extends StatefulWidget {
  const KamarListScreen({super.key});

  @override
  State<KamarListScreen> createState() => _KamarListScreenState();
}

class _KamarListScreenState extends State<KamarListScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _q = '';
  Map<String, String> _filter = {};
  List _kategori = [];

  @override
  void initState() {
    super.initState();
    Api.get('/kategori').then((v) {
      if (mounted) setState(() => _kategori = v as List);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => _q = v.trim());
    });
  }

  Future<void> _openFilter() async {
    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _FilterSheet(kategori: _kategori, initial: _filter),
    );
    if (result != null) setState(() => _filter = result);
  }

  String _chipLabel(String key, String value) {
    switch (key) {
      case 'id_kategori':
        for (final k in _kategori) {
          if ('${k['id_kategori']}' == value) return '${k['nama_kategori']}';
        }
        return 'Kategori';
      case 'id_tipe':
        for (final k in _kategori) {
          for (final t in (k['tipe'] as List)) {
            if ('${t['id_tipe']}' == value) return '${t['nama_tipe']}';
          }
        }
        return 'Tipe';
      case 'harga_min':
        return '≥ ${rupiah(value)}';
      case 'harga_max':
        return '≤ ${rupiah(value)}';
      default:
        return value[0].toUpperCase() + value.substring(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: Column(children: [
        PageHeader(
          title: 'Cari Kamar',
          subtitle: 'Temukan kamar yang cocok untukmu',
          trailing: IconButton.filledTonal(
            icon: const Icon(Icons.category_rounded),
            tooltip: 'Kategori dan Tipe',
            onPressed: () => pushPage(context, const KategoriScreen(isAdmin: false)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onChanged: _onChanged,
                onSubmitted: (v) => setState(() => _q = v.trim()),
                decoration: fieldDec(context, 'Cari kamar, tipe, atau nama kos', icon: Icons.search_rounded).copyWith(
                  suffixIcon: _q.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _search.clear();
                            setState(() => _q = '');
                          },
                        ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Badge(
              isLabelVisible: _filter.isNotEmpty,
              label: Text('${_filter.length}'),
              child: Material(
                color: cs.primary,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _openFilter,
                  child: const SizedBox(width: 52, height: 52, child: Icon(Icons.tune_rounded, color: Colors.white)),
                ),
              ),
            ),
          ]).animate().fadeIn(delay: 150.ms).slideY(begin: 0.2, end: 0),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _filter.isEmpty
              ? const SizedBox(width: double.infinity)
              : SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      for (final e in _filter.entries)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: InputChip(
                            label: Text(_chipLabel(e.key, e.value)),
                            onDeleted: () => setState(() => _filter = {..._filter}..remove(e.key)),
                          ).animate().fadeIn().scaleXY(begin: 0.8, end: 1),
                        ),
                    ],
                  ),
                ),
        ),
        Expanded(
          child: AsyncBody(
            key: ValueKey('$_q|$_filter'),
            loader: () => Api.get('/kamar', query: {'q': _q, ..._filter}),
            skeleton: const _KamarSkeleton(),
            builder: (context, data, reload) {
              final list = (data as List).cast<Map>();
              return RefreshIndicator(
                onRefresh: reload,
                child: list.isEmpty
                    ? const EmptyState(icon: Icons.search_off_rounded, text: 'Kamar tidak ditemukan.\nCoba ubah kata kunci atau filter.')
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: list.length + 1,
                        itemBuilder: (_, i) {
                          if (i == 0) {
                            return Padding(
                              padding: const EdgeInsets.only(left: 4, bottom: 10),
                              child: Text('${list.length} kamar ditemukan',
                                  style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6), fontWeight: FontWeight.w600)),
                            );
                          }
                          final k = list[i - 1];
                          return KamarCard(
                            kamar: k,
                            onTap: () => pushPage(context, KamarDetailScreen(id: k['id_kamar'] as int)),
                          ).enter(i - 1);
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

class _KamarSkeleton extends StatelessWidget {
  const _KamarSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: const [
        Skeleton(h: 270, r: 22),
        SizedBox(height: 14),
        Skeleton(h: 270, r: 22),
      ],
    );
  }
}

/// Kartu kamar dengan foto besar. Dipakai di daftar User dan daftar kelola Admin.
class KamarCard extends StatelessWidget {
  final Map kamar;
  final VoidCallback onTap;
  final Widget? menu;
  const KamarCard({super.key, required this.kamar, required this.onTap, this.menu});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final id = toNum(kamar['id_kamar']).toInt();
    final tipe = kamar['tipe'] as Map?;
    final kat = tipe?['kategori'] as Map?;
    final fas = ((kamar['fasilitas'] as List?) ?? const []).cast<Map>();

    return AppCard(
      padding: null,
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Stack(children: [
          Hero(tag: 'kamar-$id', child: NetImage(kamar['foto_utama_url'], width: double.infinity, height: 170, seed: id)),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withValues(alpha: 0.55)],
                  stops: const [0.5, 1],
                ),
              ),
            ),
          ),
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              decoration: BoxDecoration(color: cs.surface, borderRadius: BorderRadius.circular(20)),
              child: StatusChip('${kamar['status_ketersediaan']}'),
            ),
          ),
          if (menu != null)
            Positioned(
              top: 6,
              right: 6,
              child: Container(decoration: BoxDecoration(color: cs.surface.withValues(alpha: 0.92), shape: BoxShape.circle), child: menu),
            ),
          Positioned(
            left: 14,
            bottom: 10,
            child: Text.rich(TextSpan(children: [
              TextSpan(text: rupiah(kamar['harga_per_bulan']), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const TextSpan(text: ' /bulan', style: TextStyle(fontSize: 12)),
            ]), style: const TextStyle(color: Colors.white)),
          ),
        ]),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Kamar ${kamar['nomor_kamar']} • ${kamar['kos']?['nama_kos'] ?? ''}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text('${kat?['nama_kategori'] ?? ''} • ${tipe?['nama_tipe'] ?? ''} • ${tipe?['ukuran'] ?? '-'}',
                style: TextStyle(fontSize: 12.5, color: cs.onSurface.withValues(alpha: 0.6))),
            if (fas.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final f in fas.take(4))
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(color: cs.primary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(facilityIcon('${f['nama_fasilitas']}'), size: 14, color: cs.primary),
                      const SizedBox(width: 4),
                      Text('${f['nama_fasilitas']}', style: TextStyle(fontSize: 11, color: cs.primary, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                if (fas.length > 4)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    child: Text('+${fas.length - 4}', style: TextStyle(fontSize: 11, color: cs.onSurface.withValues(alpha: 0.6))),
                  ),
              ]),
            ],
          ]),
        ),
      ]),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  final List kategori;
  final Map<String, String> initial;
  const _FilterSheet({required this.kategori, required this.initial});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  String? _kat, _tipe, _status;
  late final TextEditingController _min = TextEditingController(text: widget.initial['harga_min'] ?? '');
  late final TextEditingController _max = TextEditingController(text: widget.initial['harga_max'] ?? '');

  @override
  void initState() {
    super.initState();
    _kat = widget.initial['id_kategori'];
    _tipe = widget.initial['id_tipe'];
    _status = widget.initial['status'];
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  List<Map> get _tipeOptions {
    final out = <Map>[];
    for (final k in widget.kategori) {
      if (_kat == null || '${k['id_kategori']}' == _kat) out.addAll((k['tipe'] as List).cast<Map>());
    }
    return out;
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800)),
      );

  void _range(String min, String max) => setState(() {
        _min.text = min;
        _max.text = max;
      });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Filter Kamar', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          _label('Kategori'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final k in widget.kategori)
              ChoiceChip(
                label: Text('${k['nama_kategori']}'),
                selected: _kat == '${k['id_kategori']}',
                onSelected: (s) => setState(() {
                  _kat = s ? '${k['id_kategori']}' : null;
                  _tipe = null;
                }),
              ),
          ]),
          _label('Tipe'),
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in _tipeOptions)
                ChoiceChip(
                  label: Text('${t['nama_tipe']} (${t['ukuran'] ?? '-'})'),
                  selected: _tipe == '${t['id_tipe']}',
                  onSelected: (s) => setState(() => _tipe = s ? '${t['id_tipe']}' : null),
                ),
            ]),
          ),
          _label('Ketersediaan'),
          Wrap(spacing: 8, children: [
            for (final s in const ['tersedia', 'terisi', 'perawatan'])
              ChoiceChip(
                label: Text(s[0].toUpperCase() + s.substring(1)),
                selected: _status == s,
                onSelected: (v) => setState(() => _status = v ? s : null),
              ),
          ]),
          _label('Harga per bulan'),
          Row(children: [
            Expanded(
              child: TextField(controller: _min, keyboardType: TextInputType.number, decoration: fieldDec(context, 'Min')),
            ),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('–')),
            Expanded(
              child: TextField(controller: _max, keyboardType: TextInputType.number, decoration: fieldDec(context, 'Maks')),
            ),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            ActionChip(label: const Text('< 1 jt'), onPressed: () => _range('', '1000000')),
            ActionChip(label: const Text('1 – 1,5 jt'), onPressed: () => _range('1000000', '1500000')),
            ActionChip(label: const Text('> 1,5 jt'), onPressed: () => _range('1500000', '')),
          ]),
          const SizedBox(height: 22),
          Row(children: [
            Expanded(
              child: OutlinedButton(onPressed: () => Navigator.pop(context, <String, String>{}), child: const Text('Reset')),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: GradientButton(
                label: 'Terapkan',
                icon: Icons.check_rounded,
                onPressed: () => Navigator.pop(context, <String, String>{
                  if (_kat != null) 'id_kategori': _kat!,
                  if (_tipe != null) 'id_tipe': _tipe!,
                  if (_min.text.trim().isNotEmpty) 'harga_min': _min.text.trim(),
                  if (_max.text.trim().isNotEmpty) 'harga_max': _max.text.trim(),
                  if (_status != null) 'status': _status!,
                }),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

// =================================================================== DETAIL KAMAR
/// Fitur 6: detail kamar beserta foto dan fasilitas.
class KamarDetailScreen extends StatelessWidget {
  final int id;
  const KamarDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: Stack(children: [
        AsyncBody(
          loader: () => Api.get('/kamar/$id'),
          skeleton: const _DetailSkeleton(),
          builder: (context, data, reload) {
            final k = data as Map;
            final foto = (k['foto'] as List).cast<Map>();
            final tipe = k['tipe'] as Map?;
            final kat = tipe?['kategori'] as Map?;
            final kos = k['kos'] as Map?;
            final fas = (k['fasilitas'] as List).cast<Map>();
            final tersedia = k['status_ketersediaan'] == 'tersedia';

            return Stack(children: [
              CustomScrollView(slivers: [
                SliverAppBar(
                  expandedHeight: 330,
                  automaticallyImplyLeading: false,
                  stretch: true,
                  backgroundColor: Colors.transparent,
                  flexibleSpace: FlexibleSpaceBar(background: _Gallery(foto: foto, id: id)),
                  bottom: PreferredSize(
                    preferredSize: const Size.fromHeight(26),
                    child: Container(
                      height: 26,
                      decoration: BoxDecoration(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(
                          child: Text('Kamar ${k['nomor_kamar']}',
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                        ),
                        StatusChip('${k['status_ketersediaan']}'),
                      ]).enter(0),
                      const SizedBox(height: 6),
                      Row(children: [
                        const Icon(Icons.apartment_rounded, size: 16, color: kPrimary),
                        const SizedBox(width: 6),
                        Text('${kos?['nama_kos'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ]).enter(1),
                      const SizedBox(height: 4),
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Icon(Icons.place_rounded, size: 16, color: cs.onSurface.withValues(alpha: 0.5)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text('${kos?['alamat'] ?? '-'}', style: TextStyle(color: cs.onSurface.withValues(alpha: 0.65))),
                        ),
                      ]).enter(2),
                      const SizedBox(height: 18),
                      Row(children: [
                        Expanded(child: _InfoTile(icon: Icons.category_rounded, label: 'Kategori', value: '${kat?['nama_kategori'] ?? '-'}')),
                        const SizedBox(width: 10),
                        Expanded(child: _InfoTile(icon: Icons.meeting_room_rounded, label: 'Tipe', value: '${tipe?['nama_tipe'] ?? '-'}')),
                        const SizedBox(width: 10),
                        Expanded(child: _InfoTile(icon: Icons.straighten_rounded, label: 'Ukuran', value: '${tipe?['ukuran'] ?? '-'}')),
                      ]).enter(3),
                      if ((k['deskripsi'] ?? '').toString().isNotEmpty) ...[
                        const SizedBox(height: 22),
                        const Text('Deskripsi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        Text('${k['deskripsi']}', style: TextStyle(height: 1.5, color: cs.onSurface.withValues(alpha: 0.75))),
                      ],
                      const SizedBox(height: 22),
                      const Text('Fasilitas', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      if (fas.isEmpty)
                        Text('Belum ada data fasilitas.', style: TextStyle(color: cs.onSurface.withValues(alpha: 0.5)))
                      else
                        Wrap(spacing: 10, runSpacing: 10, children: [
                          for (var i = 0; i < fas.length; i++)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: cs.surface,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 4))],
                              ),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                Icon(facilityIcon('${fas[i]['nama_fasilitas']}'), size: 18, color: kPrimary),
                                const SizedBox(width: 8),
                                Text('${fas[i]['nama_fasilitas']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                              ]),
                            ).animate().fadeIn(delay: (350 + 70 * i).ms).scaleXY(begin: 0.8, end: 1, curve: Curves.easeOutBack),
                        ]),
                    ]),
                  ),
                ),
              ]),
              if (!isAdmin)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: EdgeInsets.fromLTRB(20, 14, 20, 14 + MediaQuery.of(context).padding.bottom),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 24, offset: const Offset(0, -6))],
                    ),
                    child: Row(children: [
                      Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        Text('Harga', style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
                        CountUp(toNum(k['harga_per_bulan']),
                            formatter: (v) => rupiah(v),
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        Text('per bulan', style: TextStyle(fontSize: 11, color: cs.onSurface.withValues(alpha: 0.6))),
                      ]),
                      const SizedBox(width: 16),
                      Expanded(
                        child: GradientButton(
                          label: tersedia ? 'Ajukan Pemesanan' : 'Tidak tersedia',
                          icon: tersedia ? Icons.event_available_rounded : Icons.block_rounded,
                          onPressed: tersedia ? () => pushPage(context, PemesananFormScreen(kamar: k)) : null,
                        ),
                      ),
                    ]),
                  ).animate().slideY(begin: 1, end: 0, duration: 600.ms, delay: 300.ms, curve: Curves.easeOutCubic),
                ),
            ]);
          },
        ),
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          left: 14,
          child: Material(
            color: Colors.black38,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.pop(context),
              child: const SizedBox(width: 42, height: 42, child: Icon(Icons.arrow_back_rounded, color: Colors.white)),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Gallery extends StatefulWidget {
  final List<Map> foto;
  final int id;
  const _Gallery({required this.foto, required this.id});

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  final _pc = PageController();
  int _p = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final foto = widget.foto;
    return Stack(fit: StackFit.expand, children: [
      if (foto.isEmpty)
        Hero(tag: 'kamar-${widget.id}', child: NetImage(null, seed: widget.id))
      else
        PageView.builder(
          controller: _pc,
          itemCount: foto.length,
          onPageChanged: (i) => setState(() => _p = i),
          itemBuilder: (_, i) {
            final img = NetImage(foto[i]['url'], seed: widget.id);
            return i == 0 ? Hero(tag: 'kamar-${widget.id}', child: img) : img;
          },
        ),
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: 110,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black.withValues(alpha: 0.45), Colors.transparent]),
          ),
        ),
      ),
      if (foto.length > 1)
        Positioned(
          bottom: 40,
          left: 0,
          right: 0,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < foto.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _p ? 24 : 7,
                height: 7,
                decoration: BoxDecoration(color: i == _p ? Colors.white : Colors.white54, borderRadius: BorderRadius.circular(4)),
              ),
          ]),
        ),
    ]);
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoTile({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 5))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: kPrimary),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(fontSize: 11, color: cs.onSurface.withValues(alpha: 0.55))),
        Text(value, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
      ]),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: const [
        Skeleton(h: 330, r: 0),
        Padding(
          padding: EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Skeleton(w: 200, h: 26),
            SizedBox(height: 12),
            Skeleton(w: 140, h: 14),
            SizedBox(height: 22),
            Row(children: [
              Expanded(child: Skeleton(h: 84, r: 18)),
              SizedBox(width: 10),
              Expanded(child: Skeleton(h: 84, r: 18)),
              SizedBox(width: 10),
              Expanded(child: Skeleton(h: 84, r: 18)),
            ]),
          ]),
        ),
      ],
    );
  }
}

// =================================================================== FORM PEMESANAN
/// Fitur 7: form pengajuan pemesanan kamar.
class PemesananFormScreen extends StatefulWidget {
  final Map kamar;
  const PemesananFormScreen({super.key, required this.kamar});

  @override
  State<PemesananFormScreen> createState() => _PemesananFormScreenState();
}

class _PemesananFormScreenState extends State<PemesananFormScreen> {
  DateTime? _mulai;
  int _bulan = 1;
  final _catatan = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _mulai ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (d != null) setState(() => _mulai = d);
  }

  Future<void> _kirim() async {
    if (_mulai == null) return snack(context, 'Pilih tanggal mulai sewa terlebih dahulu.', error: true);

    setState(() => _busy = true);
    try {
      await Api.post('/pemesanan', {
        'id_kamar': widget.kamar['id_kamar'],
        'tanggal_mulai_sewa': DateFormat('yyyy-MM-dd').format(_mulai!),
        'durasi_sewa': _bulan,
        'catatan': _catatan.text.trim(),
      });
      if (!mounted) return;
      setState(() => _busy = false);
      await showSuccessDialog(context, 'Pengajuan Terkirim',
          'Menunggu konfirmasi pemilik kos. Pantau statusnya di menu Riwayat dan Notifikasi.');
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        snack(context, e.toString(), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final harga = toNum(widget.kamar['harga_per_bulan']);
    final total = harga * _bulan;
    final id = toNum(widget.kamar['id_kamar']).toInt();

    return Scaffold(
      appBar: AppBar(title: const Text('Ajukan Pemesanan')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
        AppCard(
          child: Row(children: [
            ClipRRect(borderRadius: BorderRadius.circular(16), child: NetImage(widget.kamar['foto_utama_url'], width: 72, height: 72, seed: id)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Kamar ${widget.kamar['nomor_kamar']} • ${widget.kamar['kos']?['nama_kos'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('${rupiah(harga)} / bulan', style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w700)),
              ]),
            ),
          ]),
        ).enter(0),
        const SectionTitle('Tanggal mulai sewa'),
        AppCard(
          onTap: _pilihTanggal,
          child: Row(children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: kPrimary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.calendar_month_rounded, color: kPrimary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  _mulai == null ? 'Pilih tanggal' : DateFormat('EEEE, d MMMM yyyy').format(_mulai!),
                  key: ValueKey(_mulai),
                  style: TextStyle(fontWeight: FontWeight.w700, color: _mulai == null ? cs.onSurface.withValues(alpha: 0.5) : null),
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ]),
        ).enter(1),
        const SectionTitle('Durasi sewa'),
        AppCard(
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton.filledTonal(
                onPressed: _bulan > 1 ? () => setState(() => _bulan--) : null,
                icon: const Icon(Icons.remove_rounded),
              ),
              SizedBox(
                width: 130,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (c, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
                  child: Text('$_bulan bulan',
                      key: ValueKey(_bulan),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                ),
              ),
              IconButton.filledTonal(
                onPressed: _bulan < 60 ? () => setState(() => _bulan++) : null,
                icon: const Icon(Icons.add_rounded),
              ),
            ]),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              for (final b in const [1, 3, 6, 12])
                ChoiceChip(label: Text('$b bln'), selected: _bulan == b, onSelected: (_) => setState(() => _bulan = b)),
            ]),
          ]),
        ).enter(2),
        const SectionTitle('Catatan (opsional)'),
        TextField(
          controller: _catatan,
          maxLines: 3,
          decoration: fieldDec(context, 'Tulis catatan untuk pemilik kos', icon: Icons.edit_note_rounded),
        ).enter(3),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: kGradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('${rupiah(harga)} × $_bulan bulan', style: const TextStyle(color: Colors.white70)),
            ]),
            const Divider(color: Colors.white24, height: 22),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Total harga', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              CountUp(total,
                  formatter: (v) => rupiah(v),
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
            ]),
          ]),
        ).enter(4),
        const SizedBox(height: 22),
        GradientButton(label: 'Kirim Pengajuan', icon: Icons.send_rounded, loading: _busy, onPressed: _kirim).enter(5),
      ]),
    );
  }
}
