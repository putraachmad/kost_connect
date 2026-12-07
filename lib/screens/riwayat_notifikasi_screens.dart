import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../auth_provider.dart';
import '../utils.dart';

// =================================================================== RIWAYAT
/// Fitur 12: riwayat pemesanan (User: milik sendiri, Admin: untuk kamar di kosnya).
class RiwayatScreen extends StatefulWidget {
  const RiwayatScreen({super.key});

  @override
  State<RiwayatScreen> createState() => _RiwayatScreenState();
}

class _RiwayatScreenState extends State<RiwayatScreen> {
  String _f = 'semua';

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    return Scaffold(
      body: Column(children: [
        PageHeader(
          title: 'Riwayat Pemesanan',
          subtitle: isAdmin ? 'Seluruh pemesanan di kos Anda' : 'Semua pengajuan sewa Anda',
        ),
        Expanded(
          child: AsyncBody(
            loader: () => Api.get('/pemesanan'),
            builder: (context, data, reload) {
              final all = (data as List).cast<Map>();
              int count(String s) => s == 'semua' ? all.length : all.where((p) => p['status_pemesanan'] == s).length;
              final list = _f == 'semua' ? all : all.where((p) => p['status_pemesanan'] == _f).toList();

              return Column(children: [
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      for (final s in const ['semua', 'menunggu', 'diterima', 'ditolak'])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text('${s[0].toUpperCase()}${s.substring(1)} (${count(s)})'),
                            selected: _f == s,
                            onSelected: (_) => setState(() => _f = s),
                          ),
                        ),
                    ],
                  ),
                ).animate().fadeIn(delay: 100.ms),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: reload,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 320),
                      child: list.isEmpty
                          ? KeyedSubtree(
                              key: ValueKey('kosong-$_f'),
                              child: const EmptyState(icon: Icons.receipt_long_rounded, text: 'Belum ada riwayat pemesanan.'),
                            )
                          : ListView.builder(
                              key: ValueKey('list-$_f'),
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              itemCount: list.length,
                              itemBuilder: (_, i) => PemesananCard(p: list[i], showPenyewa: isAdmin).enter(i),
                            ),
                    ),
                  ),
                ),
              ]);
            },
          ),
        ),
      ]),
    );
  }
}

class PemesananCard extends StatelessWidget {
  final Map p;
  final bool showPenyewa;
  final Widget? actions;
  const PemesananCard({super.key, required this.p, this.showPenyewa = false, this.actions});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final status = '${p['status_pemesanan']}';
    final color = statusColor(status);
    final kamar = p['kamar'] as Map?;
    final kos = kamar?['kos'] as Map?;
    final penyewa = p['penyewa'] as Map?;

    Widget line(IconData i, String t) => Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Row(children: [
            Icon(i, size: 15, color: cs.onSurface.withValues(alpha: 0.5)),
            const SizedBox(width: 8),
            Expanded(child: Text(t, style: const TextStyle(fontSize: 13))),
          ]),
        );

    return AppCard(
      padding: null,
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(width: 5, color: color),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
                    child: Icon(statusIcon(status), color: color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Kamar ${kamar?['nomor_kamar'] ?? '-'}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      Text('${kos?['nama_kos'] ?? ''}', style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
                    ]),
                  ),
                  StatusChip(status),
                ]),
                const SizedBox(height: 8),
                if (showPenyewa && penyewa != null) line(Icons.person_rounded, '${penyewa['nama_lengkap']} • ${penyewa['no_telepon']}'),
                line(Icons.event_rounded, 'Mulai ${tgl(p['tanggal_mulai_sewa'])} • ${p['durasi_sewa']} bulan'),
                line(Icons.payments_rounded, 'Total ${rupiah(p['total_harga'])}'),
                line(Icons.schedule_rounded, 'Diajukan ${tgl(p['tanggal_pemesanan'])}'),
                if ((p['catatan'] ?? '').toString().isNotEmpty) line(Icons.sticky_note_2_outlined, '${p['catatan']}'),
                if (status == 'ditolak' && (p['alasan_penolakan'] ?? '').toString().isNotEmpty)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(top: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
                    child: Text('Alasan: ${p['alasan_penolakan']}', style: TextStyle(color: color, fontSize: 12.5)),
                  ),
                if (actions != null) ...[const SizedBox(height: 14), actions!],
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

// =================================================================== NOTIFIKASI
/// Fitur 11: notifikasi status pemesanan. Membuka layar ini menandai notifikasi sudah dibaca.
class NotifikasiScreen extends StatelessWidget {
  const NotifikasiScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: Column(children: [
        const PageHeader(title: 'Notifikasi', subtitle: 'Pembaruan status pemesanan'),
        Expanded(
          child: AsyncBody(
            loader: () => Api.get('/notifikasi'),
            builder: (context, data, reload) {
              final list = (data as List).cast<Map>();
              return RefreshIndicator(
                onRefresh: reload,
                child: list.isEmpty
                    ? const EmptyState(icon: Icons.notifications_off_rounded, text: 'Belum ada notifikasi.')
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: list.length,
                        itemBuilder: (_, i) {
                          final n = list[i];
                          final baru = n['status_baca'] == 'belum';
                          final judul = '${n['judul']}'.toLowerCase();
                          final Color c = judul.contains('diterima')
                              ? const Color(0xFF16A34A)
                              : judul.contains('ditolak')
                                  ? const Color(0xFFDC2626)
                                  : kPrimary;
                          final IconData icon = judul.contains('diterima')
                              ? Icons.check_circle_rounded
                              : judul.contains('ditolak')
                                  ? Icons.cancel_rounded
                                  : Icons.mark_email_unread_rounded;
                          return AppCard(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(15)),
                                child: Icon(icon, color: c),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Row(children: [
                                    Expanded(
                                      child: Text('${n['judul']}',
                                          style: TextStyle(fontWeight: baru ? FontWeight.w800 : FontWeight.w600)),
                                    ),
                                    if (baru)
                                      Container(
                                        width: 10,
                                        height: 10,
                                        decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle),
                                      ).animate(onPlay: (ctl) => ctl.repeat(reverse: true)).scaleXY(begin: 0.7, end: 1.2, duration: 800.ms),
                                  ]),
                                  const SizedBox(height: 4),
                                  Text('${n['pesan']}', style: TextStyle(height: 1.4, color: cs.onSurface.withValues(alpha: 0.75), fontSize: 13)),
                                  const SizedBox(height: 8),
                                  Text(tgl(n['tanggal_kirim']), style: TextStyle(fontSize: 11, color: cs.onSurface.withValues(alpha: 0.5))),
                                ]),
                              ),
                            ]),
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
