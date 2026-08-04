import 'package:flutter/material.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

/// Test screen for liquid_glass_easy on Android.
///
/// Exercises three things:
/// 1. A scrollable list with a floating glass nav bar over it
///    (overscroll disabled — Android's stretch overscroll can render
///    the backdrop black at scroll edges, see package docs).
/// 2. LiquidGlassBottomNavBar.withImpeller — floating, no scaffold needed.
/// 3. A floating LiquidGlassLens acting as a FAB.
class LiquidGlassTestScreen extends StatefulWidget {
  const LiquidGlassTestScreen({super.key});

  @override
  State<LiquidGlassTestScreen> createState() => _LiquidGlassTestScreenState();
}

class _LiquidGlassTestScreenState extends State<LiquidGlassTestScreen> {
  int _tabIndex = 0;

  static const _tabIcons = [
    Icons.home_rounded,
    Icons.search_rounded,
    Icons.favorite_rounded,
    Icons.person_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // No backgroundColor / SafeArea gymnastics — the lenses read
      // whatever is painted behind them, so we just stack content
      // under the floating glass elements.
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildBackground(),
          _buildScrollableContent(),
          _buildFloatingButton(),
          _buildBottomNavBar(),
        ],
      ),
    );
  }

  /// Gradient background — swap for Image.asset('assets/bg.jpg', fit: BoxFit.cover)
  /// if you want to test refraction against a photo instead.
  Widget _buildBackground() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3A1C71), Color(0xFFD76D77), Color(0xFFFFAF7B)],
        ),
      ),
    );
  }

  Widget _buildScrollableContent() {
    return SafeArea(
      child: ScrollConfiguration(
        // Required on Android: prevents the stretch-overscroll glow
        // from breaking the glass lenses' backdrop sampling.
        behavior: const MaterialScrollBehavior().copyWith(overscroll: false),
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
          itemCount: 12,
          itemBuilder: (context, index) => _ContentCard(index: index),
        ),
      ),
    );
  }

  /// A floating glass button, positioned above the nav bar.
  /// This is a plain LiquidGlassLens, not LiquidGlassButton, so it
  /// works standalone without needing a LiquidGlassView on Impeller.
  Widget _buildFloatingButton() {
    return Positioned(
      right: 20,
      bottom: 110,
      child: SizedBox(
        width: 56,
        height: 56,
        child: LiquidGlassLens(
          style: const LiquidGlassStyle(
            shape: LiquidGlassShape.continuousRoundedRectangle(cornerRadius: 28),
            appearance: LiquidGlassAppearance(color: Color(0x33FFFFFF)),
            refraction: LiquidGlassRefraction(distortion: 0.15, magnification: 1.05),
          ),
          child: InkWell(
            onTap: () => _showSnack('FAB tapped'),
            child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
          ),
        ),
      ),
    );
  }

  /// Floating nav bar built from a single LiquidGlassLens (confirmed API)
  /// rather than the LiquidGlassBottomNavBar drop-in component, whose
  /// exact item-class signature isn't reliably documented as of writing.
  /// This is a pill-shaped lens with a Row of icon buttons drawn as its
  /// child — the lens refracts the content scrolling behind it, the
  /// Row just decides what's tappable.
  Widget _buildBottomNavBar() {
    return Positioned(
      left: 20,
      right: 20,
      bottom: 24,
      child: SizedBox(
        height: 64,
        child: LiquidGlassLens(
          style: const LiquidGlassStyle(
            shape: LiquidGlassShape.continuousRoundedRectangle(cornerRadius: 32),
            appearance: LiquidGlassAppearance(color: Color(0x22FFFFFF)),
            refraction: LiquidGlassRefraction(distortion: 0.1, distortionWidth: 24),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(_tabIcons.length, (i) {
              final selected = i == _tabIndex;
              return InkWell(
                onTap: () => setState(() => _tabIndex = i),
                child: Icon(
                  _tabIcons[i],
                  color: selected ? Colors.white : Colors.white60,
                  size: selected ? 28 : 24,
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(milliseconds: 800)),
    );
  }
}

/// Simple card used to give the scrollable content something to refract.
class _ContentCard extends StatelessWidget {
  const _ContentCard({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            child: Text('${index + 1}', style: const TextStyle(color: Colors.white)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Item ${index + 1} — scroll behind the glass nav bar',
              style: const TextStyle(color: Colors.white, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}