import 'package:flutter/material.dart';

import '../../app/design/app_tokens.dart';
import '../../l10n/gen/app_localizations.dart';
import 'app_icons.dart';

/// The TripSense mark: a white compass on black (tool/generate_icons.py).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    // The black tile needs an edge on a dark page.
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * 0.32),
      border: Theme.of(context).brightness == Brightness.dark
          ? Border.all(color: context.colors.input)
          : null,
    ),
    child: Image.asset(
      'assets/images/logo.png',
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    ),
  );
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
/// reduced). Vietnamese destinations, same sources as the web app.
class PhotoCollage extends StatefulWidget {
  const PhotoCollage({super.key});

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
      'Hà Nội',
      'assets/images/auth-hanoi.jpg',
      0.02,
      0.1,
      0.36,
      0.82,
      -0.1,
    ),
    _Print('Hội An', 'assets/images/auth-hoian.jpg', 0.3, 0.0, 0.4, 0.62, 0.07),
    _Print(
      'Đà Nẵng',
      'assets/images/auth-danang.jpg',
      0.62,
      0.28,
      0.36,
      0.7,
      -0.05,
    ),
  ];

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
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
    return Semantics(
      excludeSemantics: true,
      child: SizedBox(
        height: 168,
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            const h = 168.0;
            return AnimatedBuilder(
              animation: _controller,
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
    );
  }

  Widget _positioned(
    _Print p,
    int i,
    double w,
    double h,
    AppColors colors,
    TextStyle? caption,
  ) {
    final t = Curves.easeOutCubic.transform(
      ((_controller.value - i * 0.22) / 0.56).clamp(0.0, 1.0),
    );
    return Positioned(
      left: p.x * w,
      top: p.y * h + (1 - t) * 14,
      width: p.w * w,
      height: p.h * h,
      child: Opacity(
        opacity: t,
        child: Transform.rotate(
          angle: p.turns * t,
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
                      child: Image.asset(
                        p.asset,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        cacheWidth: 400,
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
