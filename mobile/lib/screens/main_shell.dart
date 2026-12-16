import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../state/tbf_store.dart';
import 'account_tab.dart';
import 'home_tab.dart';
import 'ticket_tab.dart';

/// Strict 3-button bottom navigation shell extending cleanly to bottom edge with tiny dot under active label.
class MainShell extends StatelessWidget {
  final TbfStore store;
  const MainShell({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final s = store.str;
        final pages = [
          HomeTab(store: store),
          TicketTab(store: store),
          AccountTab(store: store),
        ];

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarIconBrightness: Brightness.dark,
            systemNavigationBarContrastEnforced: false,
          ),
          child: Scaffold(
            backgroundColor: TbfColors.background,
            body: SafeArea(
              top: true,
              bottom: false,
              child: IndexedStack(
                index: store.tabIndex,
                children: pages,
              ),
            ),
            bottomNavigationBar: ColoredBox(
              color: TbfColors.surface,
              child: SafeArea(
                top: false,
                child: SizedBox(
                  height: 64,
                  child: Row(
                    children: [
                      _NavBtn(
                        icon: Icons.home_outlined,
                        activeIcon: Icons.home_rounded,
                        label: s.navHome,
                        selected: store.tabIndex == 0,
                        onTap: () => store.setTab(0),
                      ),
                      _NavBtn(
                        icon: Icons.confirmation_number_outlined,
                        activeIcon: Icons.confirmation_number_rounded,
                        label: s.navTicket,
                        badgeCount: store.hasAnyTicket ? store.myBookings.length : 0,
                        selected: store.tabIndex == 1,
                        onTap: () => store.setTab(1),
                      ),
                      _NavBtn(
                        icon: Icons.person_outline_rounded,
                        activeIcon: Icons.person_rounded,
                        label: s.navAccount,
                        selected: store.tabIndex == 2,
                        onTap: () => store.setTab(2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NavBtn extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  const _NavBtn({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final iconWidget = Icon(
      selected ? activeIcon : icon,
      size: 23,
      color: selected ? TbfColors.primary : TbfColors.muted,
    );
    return Expanded(
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (badgeCount > 0)
              Badge(
                backgroundColor: TbfColors.primary,
                label: Text('$badgeCount', style: const TextStyle(fontSize: 9.5, color: Colors.white)),
                child: iconWidget,
              )
            else
              iconWidget,
            const SizedBox(height: 3),
            Text(
              label,
              style: TbfTheme.bodyStyle(
                size: 11.5,
                weight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? TbfColors.primary : TbfColors.muted,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: selected ? 4 : 0,
              height: 4,
              decoration: const BoxDecoration(
                color: TbfColors.primary,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
