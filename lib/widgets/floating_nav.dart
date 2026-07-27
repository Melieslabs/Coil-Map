import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';

/// Height reserved for the floating nav bar's own content (not counting the
/// bottom safe-area margin). Screens use this to pad scrollable content so
/// the last item isn't hidden behind the floating bar.
const double kFloatingNavHeight = 64;
const double kFloatingNavBottomMargin = 20;

class _NavItem {
  final IconData icon;
  final String path;
  const _NavItem(this.icon, this.path);
}

const _navItems = [
  _NavItem(Icons.home_rounded, '/home'),
  _NavItem(Icons.calendar_today_rounded, '/bookings'),
  _NavItem(Icons.person_rounded, '/profile'),
];

/// Floating rounded nav bar with a frosted-glass look — sits above the
/// content with margin on all sides rather than docked to the screen edge.
class ConsumerFloatingNav extends StatelessWidget {
  final int currentIndex;
  const ConsumerFloatingNav({super.key, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            height: kFloatingNavHeight,
            decoration: BoxDecoration(
              color: AppColors.surface.withOpacity(0.75),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (var i = 0; i < _navItems.length; i++)
                  _NavIcon(
                    icon: _navItems[i].icon,
                    selected: i == currentIndex,
                    onTap: () {
                      if (i == currentIndex) return;
                      context.go(_navItems[i].path);
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _NavIcon(
      {required this.icon, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? AppColors.accent : Colors.transparent,
        ),
        child: Icon(
          icon,
          color: selected ? Colors.black : AppColors.textMuted,
          size: 22,
        ),
      ),
    );
  }
}

/// Scaffold wrapper for the three consumer tab roots (Home, Bookings,
/// Profile). Puts [body] and the floating nav in a Stack so the nav floats
/// over content instead of docking to the bottom edge.
class ConsumerScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget body;
  final int currentIndex;

  const ConsumerScaffold({
    super.key,
    this.appBar,
    required this.body,
    required this.currentIndex,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar,
      extendBody: true,
      body: Stack(
        children: [
          body,
          Positioned(
            left: 0,
            right: 0,
            bottom: kFloatingNavBottomMargin,
            child: SafeArea(
              top: false,
              child: ConsumerFloatingNav(currentIndex: currentIndex),
            ),
          ),
        ],
      ),
    );
  }
}
