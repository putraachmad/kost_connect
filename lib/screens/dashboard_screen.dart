import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../auth_provider.dart';
import '../utils.dart';
import 'kategori_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      body: Column(children: [
        _Header(auth: auth),
        Expanded(
          child: AsyncBody(
            loader: () => Api.get('/dashboard'),
            skeleton: const _DashboardSkeleton(),
            builder: (context, data, reload) {
              final kos = (data['kos'] as List).cast<Map>();
              final menunggu = toNum(data['pemesanan_menunggu']);
              final notif = toNum(data['notifikasi_belum_dibaca']);
              return RefreshIndicator(
                onRefresh: reload,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                  children: [
                    Row(children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.hourglass_top_rounded,
                          value: menunggu,
                          label: auth.isAdmin ? 'Pesanan menunggu' : 'Pengajuan menunggu',
                          colors: const [Color(0xFFF59E0B), Color(0xFFEF4444)],
                        ).enter(0),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.notifications_active_rounded,
                          value: notif,
                          label: 'Notifikasi baru',
                          colors: kGradientTeal,
                        ).enter(1),
                      ),
                    ]),
                    const SizedBox(height: 18),
                    const SectionTitle('Menu Cepat'),
                    AppCard(
                      onTap: () => pushPage(context, KategoriScreen(isAdmin: auth.isAdmin)),
                      child: Row(children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: kGradient),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(Icons.category_rounded, color: Colors.white),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(auth.isAdmin ? 'Kelola Kategori dan Tipe Kamar' : 'Kategori dan Tipe Kamar',
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(auth.isAdmin ? 'Tambah, ubah, atau hapus master data' : 'Lihat jenis kamar yang tersedia',
                                style: TextStyle(
                                    fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6))),
                          ]),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      ]),
                    ).enter(2),
                    const SizedBox(height: 4),
                    const SectionTitle('Informasi Kos'),
                    if (kos.isEmpty)
                      const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('Belum ada data kos.')))
                    else
                      for (var i = 0; i < kos.length; i++) _KosCard(k: kos[i]).enter(i + 3),
                  ],
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _Header extends StatelessWidget {
  final AuthProvider auth;
  const _Header({required this.auth});

  @override
  Widget build(BuildContext context) {
    final initial = auth.nama.isEmpty ? '?' : auth.nama.trim()[0].toUpperCase();
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 14, 12, 26),
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF312E81), kPrimary, kViolet]),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
      ),
      child: Row(children: [
        Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
          child: Text(initial, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
        ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Halo,', style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
            Text(auth.nama,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
              child: Text(auth.isAdmin ? 'Admin • Pemilik Kos' : 'User • Pencari Kos',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
            ),
          ]).animate().fadeIn(delay: 150.ms).slideX(begin: -0.08, end: 0),
        ),
        IconButton(
          icon: const Icon(Icons.logout_rounded, color: Colors.white),
          tooltip: 'Keluar',
          onPressed: () async {
            if (await confirm(context, 'Keluar', 'Yakin ingin keluar dari akun?', okLabel: 'Keluar')) {
              await auth.logout();
            }
          },
        ),
      ]),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final num value;
  final String label;
  final List<Color> colors;
  const _StatCard({required this.icon, required this.value, required this.label, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: Colors.white.withValues(alpha: 0.9)),
        const SizedBox(height: 12),
        CountUp(value, style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12)),
      ]),
    );
  }
}

class _KosCard extends StatelessWidget {
  final Map k;
  const _KosCard({required this.k});

  @override
  Widget build(BuildContext context) {
    final total = toNum(k['kamar_count']);
    final tersedia = toNum(k['kamar_tersedia_count']);
    final min = k['kamar_min_harga_per_bulan'];
    final cs = Theme.of(context).colorScheme;
    return AppCard(
      padding: null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Stack(children: [
          NetImage(k['foto_url'], width: double.infinity, height: 170, seed: toNum(k['id_kos']).toInt()),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withValues(alpha: 0.65)],
                  stops: const [0.4, 1],
                ),
              ),
            ),
          ),
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Text('Kos ${k['jenis_kos']}'.toUpperCase(),
                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: kPrimary)),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${k['nama_kos']}',
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
              Row(children: [
                const Icon(Icons.place_rounded, size: 14, color: Colors.white70),
                const SizedBox(width: 4),
                Expanded(
                  child: Text('${k['alamat']}',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ),
              ]),
            ]),
          ),
        ]),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if ((k['deskripsi'] ?? '').toString().isNotEmpty) ...[
              Text('${k['deskripsi']}', style: TextStyle(color: cs.onSurface.withValues(alpha: 0.75), height: 1.4)),
              const SizedBox(height: 14),
            ],
            Row(children: [
              Text('Ketersediaan kamar', style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
              const Spacer(),
              Text('${tersedia.toInt()} / ${total.toInt()} tersedia', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
            ]),
            const SizedBox(height: 8),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: total == 0 ? 0 : (tersedia / total).toDouble()),
              duration: const Duration(milliseconds: 1000),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(value: v, minHeight: 8, color: kTeal, backgroundColor: cs.surfaceContainerHighest),
              ),
            ),
            if (min != null) ...[
              const SizedBox(height: 14),
              Row(children: [
                const Icon(Icons.payments_rounded, size: 18, color: kPrimary),
                const SizedBox(width: 6),
                Text('Mulai ${rupiah(min)}/bulan', style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
            ],
          ]),
        ),
      ]),
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: const [
        Row(children: [
          Expanded(child: Skeleton(h: 110, r: 22)),
          SizedBox(width: 12),
          Expanded(child: Skeleton(h: 110, r: 22)),
        ]),
        SizedBox(height: 20),
        Skeleton(h: 76, r: 22),
        SizedBox(height: 20),
        Skeleton(h: 280, r: 22),
      ],
    );
  }
}
