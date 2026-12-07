import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import 'config.dart';

// ------------------------------------------------------------------ warna
const kPrimary = Color(0xFF4F46E5);
const kViolet = Color(0xFF7C3AED);
const kTeal = Color(0xFF14B8A6);
const kSky = Color(0xFF0EA5E9);
const kGradient = [kPrimary, kViolet];
const kGradientTeal = [kSky, kTeal];

const _placeholderGradients = [
  [Color(0xFF6366F1), Color(0xFFA855F7)],
  [Color(0xFF0EA5E9), Color(0xFF14B8A6)],
  [Color(0xFFF59E0B), Color(0xFFEF4444)],
  [Color(0xFF10B981), Color(0xFF3B82F6)],
];

Color statusColor(String s) => switch (s) {
      'tersedia' || 'diterima' => const Color(0xFF16A34A),
      'terisi' || 'ditolak' => const Color(0xFFDC2626),
      _ => const Color(0xFFF59E0B), // perawatan, menunggu
    };

IconData statusIcon(String s) => switch (s) {
      'tersedia' || 'diterima' => Icons.check_circle_rounded,
      'terisi' => Icons.lock_rounded,
      'perawatan' => Icons.build_circle_rounded,
      'menunggu' => Icons.hourglass_top_rounded,
      'ditolak' => Icons.cancel_rounded,
      _ => Icons.info_rounded,
    };

IconData facilityIcon(String name) {
  final n = name.toLowerCase();
  if (n.contains('ac')) return Icons.ac_unit_rounded;
  if (n.contains('wifi')) return Icons.wifi_rounded;
  if (n.contains('kasur')) return Icons.bed_rounded;
  if (n.contains('lemari')) return Icons.checkroom_rounded;
  if (n.contains('meja')) return Icons.desk_rounded;
  if (n.contains('mandi')) return Icons.shower_rounded;
  if (n.contains('kipas')) return Icons.air_rounded;
  return Icons.check_circle_outline_rounded;
}

// ------------------------------------------------------------------ format
final _rp = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

num toNum(dynamic v) => v is num ? v : (num.tryParse(v?.toString() ?? '') ?? 0);

String rupiah(dynamic v) => _rp.format(toNum(v));

String tgl(dynamic v) {
  final d = DateTime.tryParse(v?.toString() ?? '');
  return d == null ? '-' : DateFormat('d MMM yyyy').format(d.toLocal());
}

/// URL foto dari Laravel memakai APP_URL; ganti host-nya dengan alamat server yang dipakai aplikasi.
String? fixUrl(dynamic u) {
  if (u == null) return null;
  final p = Uri.tryParse(u.toString());
  if (p == null) return null;
  return '${Config.origin}${p.path}';
}

// ------------------------------------------------------------------ animasi
extension EnterAnimation on Widget {
  /// Animasi masuk berurutan (stagger) untuk item daftar.
  Widget enter([int i = 0]) => animate(delay: Duration(milliseconds: 60 * (i > 8 ? 8 : i)))
      .fadeIn(duration: 380.ms)
      .slideY(begin: 0.12, end: 0, duration: 420.ms, curve: Curves.easeOutCubic);
}

/// Navigasi dengan transisi fade + geser; kompatibel dengan Hero.
Future<T?> pushPage<T>(BuildContext context, Widget page) {
  return Navigator.of(context).push<T>(PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 420),
    reverseTransitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (_, anim, __, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0.08, 0), end: Offset.zero).animate(curved),
          child: child,
        ),
      );
    },
  ));
}

Future<T?> showAnimatedDialog<T>(BuildContext context, WidgetBuilder builder) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (c, _, __) => builder(c),
    transitionBuilder: (c, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
      return FadeTransition(
        opacity: anim,
        child: ScaleTransition(scale: Tween<double>(begin: 0.85, end: 1).animate(curved), child: child),
      );
    },
  );
}

// ------------------------------------------------------------------ umpan balik
void snack(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: error ? const Color(0xFFDC2626) : const Color(0xFF111827),
      content: Row(children: [
        Icon(error ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded, color: Colors.white),
        const SizedBox(width: 10),
        Expanded(child: Text(msg, style: const TextStyle(color: Colors.white))),
      ]),
    ));
}

Future<bool> confirm(BuildContext context, String title, String message,
    {bool danger = false, String okLabel = 'Ya'}) async {
  final r = await showAnimatedDialog<bool>(context, (c) {
    final color = danger ? const Color(0xFFDC2626) : Theme.of(c).colorScheme.primary;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.12)),
            child: Icon(danger ? Icons.delete_outline_rounded : Icons.help_outline_rounded, size: 34, color: color),
          ),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center,
              style: Theme.of(c).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal'))),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                style: danger ? FilledButton.styleFrom(backgroundColor: color) : null,
                onPressed: () => Navigator.pop(c, true),
                child: Text(okLabel),
              ),
            ),
          ]),
        ]),
      ),
    );
  });
  return r ?? false;
}

/// Dialog sukses dengan centang beranimasi.
Future<void> showSuccessDialog(BuildContext context, String title, String message) {
  return showAnimatedDialog<void>(context, (c) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            width: 120,
            height: 120,
            child: Stack(alignment: Alignment.center, children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: kTeal, width: 3)),
              )
                  .animate(onPlay: (ctl) => ctl.repeat())
                  .scaleXY(begin: 1, end: 1.7, duration: 1400.ms)
                  .fadeOut(duration: 1400.ms),
              Container(
                width: 84,
                height: 84,
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: kGradientTeal)),
                child: const Icon(Icons.check_rounded, size: 50, color: Colors.white),
              ).animate().scale(duration: 700.ms, curve: Curves.elasticOut),
            ]),
          ),
          const SizedBox(height: 8),
          Text(title,
              textAlign: TextAlign.center,
              style: Theme.of(c).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800))
              .animate()
              .fadeIn(delay: 250.ms)
              .slideY(begin: 0.3, end: 0),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center).animate().fadeIn(delay: 350.ms),
          const SizedBox(height: 24),
          FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Selesai')),
        ]),
      ),
    );
  });
}

// ------------------------------------------------------------------ form
InputDecoration fieldDec(BuildContext context, String label, {IconData? icon, String? hint, Widget? suffix}) {
  final cs = Theme.of(context).colorScheme;
  OutlineInputBorder b(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c, width: w));
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: icon == null ? null : Icon(icon),
    suffixIcon: suffix,
    filled: true,
    fillColor: cs.surfaceContainerHighest.withValues(alpha: 0.45),
    border: b(Colors.transparent),
    enabledBorder: b(Colors.transparent),
    focusedBorder: b(cs.primary, 1.6),
    errorBorder: b(cs.error),
    focusedErrorBorder: b(cs.error, 1.6),
  );
}

class FieldSpec {
  final String key;
  final String label;
  final String initial;
  final bool required;
  final int lines;
  const FieldSpec(this.key, this.label, {this.initial = '', this.required = false, this.lines = 1});
}

/// Dialog form sederhana; mengembalikan Map key -> nilai, atau null jika dibatalkan.
Future<Map<String, String>?> formDialog(BuildContext context, String title, List<FieldSpec> fields) {
  return showAnimatedDialog<Map<String, String>>(context, (c) => _FormDialog(title: title, fields: fields));
}

class _FormDialog extends StatefulWidget {
  final String title;
  final List<FieldSpec> fields;
  const _FormDialog({required this.title, required this.fields});

  @override
  State<_FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<_FormDialog> {
  final _form = GlobalKey<FormState>();
  late final List<TextEditingController> _c =
      widget.fields.map((f) => TextEditingController(text: f.initial)).toList();

  @override
  void dispose() {
    for (final c in _c) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            for (var i = 0; i < widget.fields.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextFormField(
                  controller: _c[i],
                  maxLines: widget.fields[i].lines,
                  decoration: fieldDec(context, widget.fields[i].label),
                  validator: widget.fields[i].required
                      ? (v) => (v == null || v.trim().isEmpty) ? '${widget.fields[i].label} wajib diisi' : null
                      : null,
                ),
              ),
            const SizedBox(height: 4),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Batal'))),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    if (!_form.currentState!.validate()) return;
                    Navigator.pop(context, {
                      for (var i = 0; i < widget.fields.length; i++) widget.fields[i].key: _c[i].text.trim(),
                    });
                  },
                  child: const Text('Simpan'),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ komponen UI
class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 84});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 30, offset: const Offset(0, 12))],
      ),
      child: ShaderMask(
        shaderCallback: (r) => const LinearGradient(colors: kGradient).createShader(r),
        child: Icon(Icons.apartment_rounded, size: size * 0.55, color: Colors.white),
      ),
    );
  }
}

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final double radius;
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.only(bottom: 14),
    this.onTap,
    this.radius = 22,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final r = BorderRadius.circular(radius);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: r,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: r,
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: padding == null ? child : Padding(padding: padding!, child: child)),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
        child: Row(children: [
          Expanded(child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
          if (trailing != null) trailing!,
        ]),
      );
}

class GradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;
  final List<Color> colors;
  const GradientButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.loading = false,
    this.colors = kGradient,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(18);
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: onPressed == null ? 0.5 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: r,
          onTap: loading ? null : onPressed,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: colors),
              borderRadius: r,
              boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 8))],
            ),
            child: Container(
              height: 54,
              alignment: Alignment.center,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: loading
                    ? const SizedBox(
                        key: ValueKey('loading'),
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white),
                      )
                    : Row(key: const ValueKey('label'), mainAxisSize: MainAxisSize.min, children: [
                        if (icon != null) ...[Icon(icon, color: Colors.white, size: 20), const SizedBox(width: 8)],
                        Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                      ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Angka yang berhitung naik dari 0.
class CountUp extends StatelessWidget {
  final num value;
  final TextStyle? style;
  final String Function(double)? formatter;
  const CountUp(this.value, {super.key, this.style, this.formatter});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Text(formatter != null ? formatter!(v) : '${v.round()}', style: style),
    );
  }
}

/// Mengecilkan dan menghilangkan widget dengan halus.
class Collapsible extends StatelessWidget {
  final bool collapsed;
  final Widget child;
  const Collapsible({super.key, required this.collapsed, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: collapsed ? 0.0 : 1.0),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOutCubic,
      child: child,
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: ClipRect(child: Align(alignment: Alignment.topCenter, heightFactor: v, child: c)),
      ),
    );
  }
}

class Skeleton extends StatelessWidget {
  final double? w;
  final double h;
  final double r;
  const Skeleton({super.key, this.w, this.h = 16, this.r = 10});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(r),
      ),
    ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1300.ms, color: Colors.white.withValues(alpha: 0.5));
  }
}

class SkeletonList extends StatelessWidget {
  final int count;
  const SkeletonList({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: count,
      itemBuilder: (_, __) => const AppCard(
        child: Row(children: [
          Skeleton(w: 84, h: 84, r: 18),
          SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Skeleton(h: 16),
              SizedBox(height: 10),
              Skeleton(w: 140, h: 12),
              SizedBox(height: 14),
              Skeleton(w: 90, h: 22, r: 12),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Memuat data async: skeleton shimmer saat loading, tampilan error animasi, lalu konten.
class AsyncBody extends StatefulWidget {
  final Future<dynamic> Function() loader;
  final Widget Function(BuildContext context, dynamic data, Future<void> Function() reload) builder;
  final Widget? skeleton;

  const AsyncBody({super.key, required this.loader, required this.builder, this.skeleton});

  @override
  State<AsyncBody> createState() => _AsyncBodyState();
}

class _AsyncBodyState extends State<AsyncBody> {
  late Future<dynamic> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.loader();
  }

  Future<void> _reload() async {
    final f = widget.loader();
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<dynamic>(
      future: _future,
      builder: (context, snap) {
        final Widget child;
        final String k;
        if (snap.connectionState != ConnectionState.done) {
          k = 'load';
          child = widget.skeleton ?? const SkeletonList();
        } else if (snap.hasError) {
          k = 'err';
          child = _ErrorView(message: snap.error.toString(), onRetry: _reload);
        } else {
          k = 'ok';
          child = widget.builder(context, snap.data, _reload);
        }
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: KeyedSubtree(key: ValueKey(k), child: child),
        );
      },
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.cloud_off_rounded, size: 64, color: Colors.grey)
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .moveY(begin: -5, end: 5, duration: 1200.ms, curve: Curves.easeInOut),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh_rounded), label: const Text('Coba lagi')),
        ]).animate().fadeIn().slideY(begin: 0.1, end: 0),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyState({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView(physics: const AlwaysScrollableScrollPhysics(), children: [
      const SizedBox(height: 90),
      Center(
        child: Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primary.withValues(alpha: 0.1)),
          child: Icon(icon, size: 56, color: cs.primary),
        ).animate(onPlay: (c) => c.repeat(reverse: true)).moveY(begin: -8, end: 8, duration: 1600.ms, curve: Curves.easeInOut),
      ),
      const SizedBox(height: 20),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Text(text, textAlign: TextAlign.center, style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6)))
            .animate()
            .fadeIn(delay: 200.ms),
      ),
    ]);
  }
}

class NetImage extends StatelessWidget {
  final dynamic url;
  final double? width;
  final double? height;
  final int seed;
  const NetImage(this.url, {super.key, this.width, this.height, this.seed = 0});

  @override
  Widget build(BuildContext context) {
    final u = fixUrl(url);
    final g = _placeholderGradients[seed.abs() % _placeholderGradients.length];
    final iconSize = math.min(height ?? 120, width != null && width!.isFinite ? width! : 120) * 0.38;
    Widget placeholder() => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(gradient: LinearGradient(colors: g, begin: Alignment.topLeft, end: Alignment.bottomRight)),
          child: Center(child: Icon(Icons.bed_rounded, size: iconSize, color: Colors.white.withValues(alpha: 0.85))),
        );
    if (u == null) return placeholder();
    return Image.network(
      u,
      width: width,
      height: height,
      fit: BoxFit.cover,
      frameBuilder: (ctx, child, frame, sync) => sync
          ? child
          : AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: const Duration(milliseconds: 500), child: child),
      errorBuilder: (_, __, ___) => placeholder(),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    final label = status.isEmpty ? '-' : status[0].toUpperCase() + status.substring(1);
    final pulse = status == 'menunggu' || status == 'perawatan';
    Widget dot = Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
    if (pulse) {
      dot = dot.animate(onPlay: (c) => c.repeat(reverse: true)).fade(begin: 0.3, end: 1, duration: 800.ms);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        dot,
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

/// Judul halaman untuk tab utama (menggantikan AppBar).
class PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  const PageHeader({super.key, required this.title, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
              if (subtitle != null)
                Text(subtitle!, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6))),
            ]),
          ),
          if (trailing != null) trailing!,
        ]).animate().fadeIn(duration: 400.ms).slideX(begin: -0.04, end: 0, curve: Curves.easeOutCubic),
      ),
    );
  }
}
