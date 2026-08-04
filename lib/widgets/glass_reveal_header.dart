import 'package:flutter/material.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

import '../core/theme/app_theme.dart';

class GlassRevealHeader extends StatefulWidget {
  final Widget title;
  final Widget searchBar;
  final Widget body;

  final double headerHeight;

  final double glassRevealThreshold;

  const GlassRevealHeader({
    super.key,
    required this.title,
    required this.searchBar,
    required this.body,
    this.headerHeight = 140,
    this.glassRevealThreshold = 60,
  });

  @override
  State<GlassRevealHeader> createState() => _GlassRevealHeaderState();
}

class _GlassRevealHeaderState extends State<GlassRevealHeader> {
  final ValueNotifier<double> _scrollOffset = ValueNotifier(0);

  @override
  void dispose() {
    _scrollOffset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            _scrollOffset.value =
                notification.metrics.pixels.clamp(0.0, double.infinity);
            return false;
          },
          child: Padding(
            padding: EdgeInsets.only(top: widget.headerHeight),
            child: widget.body,
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: widget.headerHeight,
              child: ValueListenableBuilder<double>(
                valueListenable: _scrollOffset,
                builder: (context, offset, _) {
                  final progress =
                      (offset / widget.glassRevealThreshold).clamp(0.0, 1.0);
                  return _GlassHeaderSurface(
                    progress: progress,
                    title: widget.title,
                    searchBar: widget.searchBar,
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GlassHeaderSurface extends StatelessWidget {
  final double progress;
  final Widget title;
  final Widget searchBar;

  const _GlassHeaderSurface({
    required this.progress,
    required this.title,
    required this.searchBar,
  });

  @override
  Widget build(BuildContext context) {
    final tintAlpha = 1.0 - (0.65 * progress);
    final blurSigma = 14.0 * progress;
    final distortion = 0.06 * progress;

    return LiquidGlassLens(
      style: LiquidGlassStyle(
        shape:
            const LiquidGlassShape.continuousRoundedRectangle(cornerRadius: 0),
        appearance: LiquidGlassAppearance(
          color: AppColors.surface.withValues(alpha: tintAlpha),
          blur: LiquidGlassBlur(sigmaX: blurSigma, sigmaY: blurSigma),
        ),
        refraction: LiquidGlassRefraction(
          distortion: distortion,
          distortionWidth: 20,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [title, const SizedBox(height: 8), searchBar],
        ),
      ),
    );
  }
}
