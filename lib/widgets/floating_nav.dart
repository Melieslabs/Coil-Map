import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';

const double kFloatingNavHeight = 64;
const double kFloatingNavBottomMargin = 20;

class _NavItem {
  final FaIconData icon;
  const _NavItem(this.icon);
}

const _navItems = [
  _NavItem(FontAwesomeIcons.house),
  _NavItem(FontAwesomeIcons.calendarDays),
  _NavItem(FontAwesomeIcons.user),
];

/// Shell wrapping the three consumer tab branches (Home, Bookings, Profile).
/// Used as the `builder` for StatefulShellRoute.indexedStack — each branch
/// keeps its own Navigator + state instead of being torn down and rebuilt
/// on every tab tap, and switching tabs is an instant swap, not a
/// push/pop transition.
class ConsumerShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  const ConsumerShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          navigationShell,
          Positioned(
            left: 0,
            right: 0,
            bottom: kFloatingNavBottomMargin,
            child: SafeArea(
              top: false,
              child: _FloatingNavBar(
                currentIndex: navigationShell.currentIndex,
                onTap: (i) => navigationShell.goBranch(
                  i,
                  // Only reset to the branch's initial location when
                  // re-tapping the tab that's already active (e.g. pops
                  // /profile/edit back to /profile). Switching tabs
                  // preserves whatever state that branch was in.
                  initialLocation: i == navigationShell.currentIndex,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  const _FloatingNavBar({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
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
                    onTap: () => onTap(i),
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
  final FaIconData icon;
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
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? AppColors.accent : Colors.transparent,
        ),
        child: FaIcon(
          icon,
          color: selected ? Colors.black : AppColors.textMuted,
          size: 18,
        ),
      ),
    );
  }
}