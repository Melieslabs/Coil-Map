import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

import '../core/theme/app_theme.dart';

const double kFloatingNavHeight = 64;
const double kFloatingNavBottomMargin = 20;

class _NavItem {
  final FaIconData icon;
  const _NavItem(this.icon);
}

const _navItems = [
  _NavItem(FontAwesomeIcons.houseChimney),
  _NavItem(FontAwesomeIcons.calendar),
  _NavItem(FontAwesomeIcons.user),
];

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
      child: SizedBox(
        height: kFloatingNavHeight,
        child: LiquidGlassLens(
          style: const LiquidGlassStyle(
            shape: LiquidGlassShape.continuousRoundedRectangle(
              cornerRadius: 32,
              borderType: OpticalBorder(ambientIntensity: 2.0),
            ),
            appearance: LiquidGlassAppearance(color: Color(0x22FFFFFF)),
            refraction:
                LiquidGlassRefraction(distortion: 0.1, distortionWidth: 24),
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
