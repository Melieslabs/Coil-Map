import 'package:flutter/material.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

import '../core/theme/app_theme.dart';

/// A pinned sliver header: greeting text collapses away on scroll,
/// leaving just the search bar pinned at the compact height — the
/// native SliverAppBar collapse pattern, but liquid glass.
///
/// At rest it matches [AppColors.background] exactly (not a card color),
/// full opacity, no blur, no border, no shadow — so it reads as part of
/// the page rather than a panel floating on top of it. As the user
/// scrolls, it interpolates into true glass and refracts whatever
/// scrolls underneath it.
///
/// Usage — inside a CustomScrollView:
/// ```dart
/// CustomScrollView(
///   slivers: [
///     GlassSliverHeader(
///       title: Column(...),      // your greeting + subtitle
///       searchBar: MySearchBar(),
///     ),
///     SliverToBoxAdapter(child: ...), // rest of your content
///   ],
/// )
/// ```
class GlassSliverHeader extends StatelessWidget {
  final Widget title;
  final Widget searchBar;

  /// Content height when fully expanded (excludes status-bar inset,
  /// added automatically).
  final double expandedContentHeight;

  /// Content height when fully collapsed — should just fit the search
  /// bar plus its own padding.
  final double collapsedContentHeight;

  /// Scroll distance (px) over which the glass effect fully kicks in.
  final double glassRevealThreshold;

  const GlassSliverHeader({
    super.key,
    required this.title,
    required this.searchBar,
    this.expandedContentHeight = 145,
    this.collapsedContentHeight = 80,
    this.glassRevealThreshold = 80,
  });

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;
    return SliverPersistentHeader(
      pinned: true,
      delegate: _GlassHeaderDelegate(
        title: title,
        searchBar: searchBar,
        maxExtent: topInset + expandedContentHeight,
        minExtent: topInset + collapsedContentHeight,
        topInset: topInset,
        glassRevealThreshold: glassRevealThreshold,
      ),
    );
  }
}

class _GlassHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget title;
  final Widget searchBar;
  final double topInset;
  final double glassRevealThreshold;
  final double _maxExtent;
  final double _minExtent;

  _GlassHeaderDelegate({
    required this.title,
    required this.searchBar,
    required double maxExtent,
    required double minExtent,
    required this.topInset,
    required this.glassRevealThreshold,
  })  : _maxExtent = maxExtent,
        _minExtent = minExtent;

  @override
  double get maxExtent => _maxExtent;

  @override
  double get minExtent => _minExtent;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    final collapseRange = _maxExtent - _minExtent;
    final collapseProgress = collapseRange <= 0
        ? 1.0
        : (shrinkOffset / collapseRange).clamp(0.0, 1.0);

    // Title shrinks in exact lockstep with the box's own height —
    // NOT an accelerated curve. If the title finished collapsing before
    // the box reached its minExtent, there'd be a stretch of the drag
    // where the box keeps shrinking with nothing left to give up,
    // which is what caused the overflow on scroll.
    final titleFactor = (1 - collapseProgress).clamp(0.0, 1.0);

    // Glass intensity is tied to raw scroll distance, not the collapse
    // animation — same signal used for the rest of the app's glass.
    final glassProgress =
        (shrinkOffset / glassRevealThreshold).clamp(0.0, 1.0);

    return _GlassHeaderSurface(
      glassProgress: glassProgress,
      titleFactor: titleFactor,
      topInset: topInset,
      title: title,
      searchBar: searchBar,
    );
  }

  @override
  bool shouldRebuild(covariant _GlassHeaderDelegate oldDelegate) => true;
}

class _GlassHeaderSurface extends StatelessWidget {
  final double glassProgress; // 0 = matches page bg, 1 = full glass
  final double titleFactor; // 0 = title fully collapsed away, 1 = visible
  final double topInset;
  final Widget title;
  final Widget searchBar;

  const _GlassHeaderSurface({
    required this.glassProgress,
    required this.titleFactor,
    required this.topInset,
    required this.title,
    required this.searchBar,
  });

  @override
  Widget build(BuildContext context) {
    final tintAlpha = 1.0 - (0.7 * glassProgress); // 1.0 -> 0.3
    final blurSigma = 16.0 * glassProgress;
    final distortion = 0.08 * glassProgress;

    return LiquidGlassLens(
      style: LiquidGlassStyle(
        // borderType, not borderWidth — the rim-light is a separate
        // render pass (OpticalBorder) that's on by default regardless
        // of borderWidth. It traces the full shape perimeter; on a
        // floating pill that's invisible, but on a full-bleed bar the
        // left/right edges sit exactly at the screen border, showing
        // up as two vertical lines. Zeroing it out here is confirmed
        // against the package's own docs, not guessed.
        shape: const LiquidGlassShape.continuousRoundedRectangle(
          cornerRadius: 0,
          lightIntensity: 0, // kills the directional specular highlight —
          // separate from borderType, and likely the actual source of
          // the vertical lines since it's independent of the rim light
          borderType: OpticalBorder(
            ambientIntensity: 0,
            borderSaturation: 0,
            borderSolidity: 0,
          ),
        ),
        appearance: LiquidGlassAppearance(
          // Page background, not card background — this is what makes
          // it read as part of the app instead of a layer on top of it.
          color: AppColors.background.withValues(alpha: tintAlpha),
          blur: LiquidGlassBlur(sigmaX: blurSigma, sigmaY: blurSigma),
        ),
        refraction: LiquidGlassRefraction(
          distortion: distortion,
          distortionWidth: 20,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, topInset + 12, 16, 12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRect(
              child: Align(
                alignment: Alignment.bottomLeft,
                heightFactor: titleFactor,
                child: Opacity(opacity: titleFactor, child: title),
              ),
            ),
            SizedBox(height: 12 * titleFactor),
            searchBar,
          ],
        ),
      ),
    );
  }
}