import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../auth_provider.dart';
import '../utils.dart';
import 'admin_screens.dart';
import 'dashboard_screen.dart';
import 'kamar_screens.dart';
import 'riwayat_notifikasi_screens.dart';

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem(this.icon, this.activeIcon, this.label);
}

/// Kerangka navigasi dengan bar bawah melayang; menu berbeda untuk Admin dan User.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _i = 0;

  static const _home =
      _NavItem(Icons.home_outlined, Icons.home_rounded, 'Beranda');
  static const _riwayat = _NavItem(
      Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Riwayat');
  static const _notif = _NavItem(
      Icons.notifications_outlined, Icons.notifications_rounded, 'Notifikasi');

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;

    final pages = isAdmin
        ? const <Widget>[
            DashboardScreen(),
            KelolaKamarScreen(),
            PesananMasukScreen(),
            RiwayatScreen(),
            NotifikasiScreen()
          ]
        : const <Widget>[
            DashboardScreen(),
            KamarListScreen(),
            RiwayatScreen(),
            NotifikasiScreen()
          ];

    final items = isAdmin
        ? const <_NavItem>[
            _home,
            _NavItem(Icons.meeting_room_outlined, Icons.meeting_room_rounded,
                'Kamar'),
            _NavItem(Icons.inbox_outlined, Icons.inbox_rounded, 'Pesanan'),
            _riwayat,
            _notif,
          ]
        : const <_NavItem>[
            _home,
            _NavItem(Icons.search_rounded, Icons.manage_search_rounded, 'Cari'),
            _riwayat,
            _notif,
          ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position:
                Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero)
                    .animate(anim),
            child: child,
          ),
        ),
        child: KeyedSubtree(key: ValueKey('$isAdmin-$_i'), child: pages[_i]),
      ),
      bottomNavigationBar: _FloatingNav(
              items: items, index: _i, onTap: (v) => setState(() => _i = v))
          .animate()
          .fadeIn(delay: 300.ms)
          .slideY(
              begin: 1, end: 0, duration: 600.ms, curve: Curves.easeOutCubic),
    );
  }
}

class _FloatingNav extends StatelessWidget {
  final List<_NavItem> items;
  final int index;
  final ValueChanged<int> onTap;
  const _FloatingNav(
      {required this.items, required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Container(
          height: 66,
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 28,
                  offset: const Offset(0, 10))
            ],
          ),
          child: LayoutBuilder(builder: (context, c) {
            final selectedFlex = items.length > 4 ? 2 : 3;
            final otherFlex = items.length > 4 ? 1 : 2;
            return Padding(
              padding: const EdgeInsets.all(6),
              child: Row(children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    flex: i == index ? selectedFlex : otherFlex,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutCubic,
                        height: 54,
                        decoration: BoxDecoration(
                          gradient: i == index
                              ? const LinearGradient(colors: kGradient)
                              : null,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: i == index
                              ? [
                                  BoxShadow(
                                      color: kPrimary.withValues(alpha: 0.35),
                                      blurRadius: 14,
                                      offset: const Offset(0, 6))
                                ]
                              : null,
                        ),
                        child: Center(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            physics: const NeverScrollableScrollPhysics(),
                            child:
                                Row(mainAxisSize: MainAxisSize.min, children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 250),
                                transitionBuilder: (ch, a) =>
                                    ScaleTransition(scale: a, child: ch),
                                child: Icon(
                                  i == index
                                      ? items[i].activeIcon
                                      : items[i].icon,
                                  key: ValueKey(
                                      '${items[i].label}-${i == index}'),
                                  color: i == index
                                      ? Colors.white
                                      : cs.onSurface.withValues(alpha: 0.55),
                                  size: 24,
                                ),
                              ),
                              AnimatedSize(
                                duration: const Duration(milliseconds: 380),
                                curve: Curves.easeOutCubic,
                                child: i == index
                                    ? Padding(
                                        padding: const EdgeInsets.only(left: 6),
                                        child: Text(items[i].label,
                                            maxLines: 1,
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 12.5)),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
              ]),
            );
          }),
        ),
      ),
    );
  }
}
