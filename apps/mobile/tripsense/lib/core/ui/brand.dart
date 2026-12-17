import 'package:flutter/material.dart';

import '../../app/design/app_tokens.dart';
import '../../l10n/gen/app_localizations.dart';
import 'app_icons.dart';

/// The TripSense mark, navy on light surfaces and white on dark ones
/// (tool/generate_icons.py).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40, this.onDark});

  final double size;

  /// Set when the surface behind the mark does not follow the theme.
  final bool? onDark;

  @override
  Widget build(BuildContext context) {
    final dark = onDark ?? Theme.of(context).brightness == Brightness.dark;
    return Image.asset(
      dark ? 'assets/images/logo-dark.png' : 'assets/images/logo.png',
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
  }
}

/// Logo mark + "TripSense" wordmark.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(size: size),
        const SizedBox(width: AppSpacing.md),
        Text(
          AppLocalizations.of(context).appName,
          style: theme.textTheme.titleLarge,
        ),
      ],
    );
  }
}

/// Three real destination photos scattered like prints on a table. They
/// land one after another once on entry (a plain fade when animations are
/// reduced). All three are Da Nang, same sources as the web app.
class PhotoCollage extends StatefulWidget {
  const PhotoCollage({
    super.key,
    this.height = 168,
    this.progress,
    this.animate = true,
  });

  final double height;

  /// Drives the prints in from off screen (the opening animation). Without
  /// it the collage plays its own short entrance.
  final Animation<double>? progress;

  /// False when the prints are already on screen from the previous page.
  final bool animate;

  static List<String> get assets => [
    for (final p in _PhotoCollageState._prints) p.asset,
  ];

  static ImageProvider imageFor(String asset) =>
      ResizeImage(AssetImage(asset), width: 600);

  @override
  State<PhotoCollage> createState() => _PhotoCollageState();
}

class _Print {
  const _Print(
    this.name,
    this.asset,
    this.x,
    this.y,
    this.w,
    this.h,
    this.turns,
  );
  final String name;
  final String asset;
  final double x; // left edge, fraction of width
  final double y; // top edge, fraction of height
  final double w;
  final double h;
  final double turns; // radians
}

class _PhotoCollageState extends State<PhotoCollage>
    with SingleTickerProviderStateMixin {
  static const _prints = [
    _Print(
      'Cầu Rồng',
      'assets/images/auth-danang-hero.jpg',
      0.02,
      0.1,
      0.36,
      0.82,
      -0.1,
    ),
    _Print(
      'Bà Nà Hills',
      'assets/images/auth-danang-bana.jpg',
      0.3,
      0.0,
      0.4,
      0.62,
      0.07,
    ),
    _Print(
      'Cầu Vàng',
      'assets/images/auth-danang.jpg',
      0.62,
      0.28,
      0.36,
      0.7,
      -0.05,
    ),
  ];

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    // Not a lazy initializer: with [PhotoCollage.progress] set nothing else
    // reads it, and dispose() would be the one to create it.
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.progress != null) return;
    if (_controller.isAnimating || _controller.isCompleted) return;
    if (!widget.animate || MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = Theme.of(
      context,
    ).textTheme.labelMedium?.copyWith(color: colors.mutedForeground);
    // The same three prints travel from the splash screen to the sign-in page.
    return Hero(
      tag: 'photo-collage',
      child: Semantics(
        excludeSemantics: true,
        child: SizedBox(
          height: widget.height,
          child: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth;
              final h = box.maxHeight;
              return AnimatedBuilder(
                animation: widget.progress ?? _controller,
                builder: (context, _) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (var i = 0; i < _prints.length; i++)
                      _positioned(_prints[i], i, w, h, colors, caption),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// Where each print starts its flight, in collage widths and heights.
  static const _from = [
    Offset(-1.25, 0.35),
    Offset(0.05, -1.7),
    Offset(1.25, 0.25),
  ];

  Widget _positioned(
    _Print p,
    int i,
    double w,
    double h,
    AppColors colors,
    TextStyle? caption,
  ) {
    final flight = widget.progress;
    final t = flight == null
        ? Curves.easeOutCubic.transform(
            ((_controller.value - i * 0.22) / 0.56).clamp(0.0, 1.0),
          )
        : Curves.easeOutQuart.transform(
            ((flight.value - i * 0.1) / 0.42).clamp(0.0, 1.0),
          );
    final from = flight == null ? Offset(0, 14 / h) : _from[i];
    // A flying print arrives more tilted than it lands.
    final spin = flight == null ? p.turns * t : p.turns * (3 - 2 * t);
    return Positioned(
      left: (p.x + (1 - t) * from.dx) * w,
      top: (p.y + (1 - t) * from.dy) * h,
      width: p.w * w,
      height: p.h * h,
      child: Opacity(
        opacity: t,
        child: Transform.rotate(
          angle: spin,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(AppRadius.md),
              boxShadow: AppShadows.float,
            ),
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Column(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.md - 4),
                      child: Image(
                        image: PhotoCollage.imageFor(p.asset),
                        width: double.infinity,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: caption,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Red-tinted rounded message box (web auth error style).
class InlineAlert extends StatelessWidget {
  const InlineAlert(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.destructive.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: colors.destructive.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(AppIcons.warningCircle, size: 18, color: colors.destructive),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.destructive,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
