import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/design/app_tokens.dart';

/// Navigation icons in the hand of the empty-state drawings: an ink outline
/// around an orange fill.
enum InkIconKind {
  explore,
  chat,
  trips,
  planner,
  saved,
  reservations,
  community,
  calendar,
  settings,
  support,
}

class InkIcon extends StatelessWidget {
  const InkIcon(this.kind, {super.key, this.size = 28, this.active = true});

  final InkIconKind kind;
  final double size;

  /// Inactive icons are the outline only, in the muted colour.
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _InkPainter(
          kind: kind,
          ink: active ? colors.foreground : colors.mutedForeground,
          paper: active ? colors.card : null,
          accent: active ? AppColors.light.brand : null,
        ),
      ),
    );
  }
}

/// Draws on a 24x24 grid.
class _InkPainter extends CustomPainter {
  const _InkPainter({
    required this.kind,
    required this.ink,
    required this.paper,
    required this.accent,
  });

  final InkIconKind kind;
  final Color ink;
  final Color? paper;
  final Color? accent;

  Paint get _line => Paint()
    ..color = ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.7
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void _shape(Canvas c, Path path, Color? fill) {
    if (fill != null) c.drawPath(path, Paint()..color = fill);
    c.drawPath(path, _line);
  }

  void _box(
    Canvas c,
    double l,
    double t,
    double r,
    double b,
    double radius,
    Color? fill,
  ) => _shape(
    c,
    Path()..addRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(radius))),
    fill,
  );

  void _circle(Canvas c, double x, double y, double r, Color? fill) => _shape(
    c,
    Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r)),
    fill,
  );

  void _stroke(Canvas c, double x1, double y1, double x2, double y2) =>
      c.drawLine(Offset(x1, y1), Offset(x2, y2), _line);

  void _dot(Canvas c, double x, double y, double r) =>
      c.drawCircle(Offset(x, y), r, Paint()..color = ink);

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 24);
    switch (kind) {
      case InkIconKind.explore:
        _circle(c, 12, 12, 10, paper);
        _shape(
          c,
          Path()
            ..moveTo(16.5, 7.5)
            ..lineTo(14, 14)
            ..lineTo(7.5, 16.5)
            ..lineTo(10, 10)
            ..close(),
          accent,
        );
      case InkIconKind.chat:
        _shape(
          c,
          Path()..addRRect(
            RRect.fromLTRBR(2, 3, 16.5, 14, const Radius.circular(5)),
          ),
          paper,
        );
        for (final x in [6.2, 9.3, 12.4]) {
          _dot(c, x, 8.5, 0.95);
        }
        _box(c, 10, 11.5, 22, 21, 4.5, accent);
      case InkIconKind.trips:
        _box(c, 9, 2, 15, 7.5, 2, paper);
        _box(c, 4, 6, 20, 20, 3.5, accent);
        _stroke(c, 9, 10, 9, 16);
        _stroke(c, 15, 10, 15, 16);
        _dot(c, 8, 22.2, 1.3);
        _dot(c, 16, 22.2, 1.3);
      case InkIconKind.planner:
        _stroke(c, 12, 6.5, 12, 3.8);
        _circle(c, 12, 2.9, 1.5, accent);
        _box(c, 1.6, 11, 4.5, 16, 1.4, paper);
        _box(c, 19.5, 11, 22.4, 16, 1.4, paper);
        _box(c, 3.8, 6.5, 20.2, 21, 5, accent);
        _dot(c, 9, 12.3, 1.45);
        _dot(c, 15, 12.3, 1.45);
        c.drawArc(
          const Rect.fromLTRB(8.5, 12, 15.5, 18),
          0.5,
          math.pi - 1,
          false,
          _line,
        );
      case InkIconKind.saved:
        _shape(
          c,
          Path()
            ..moveTo(12, 21)
            ..cubicTo(-2, 11.5, 3.5, -0.5, 12, 7)
            ..cubicTo(20.5, -0.5, 26, 11.5, 12, 21)
            ..close(),
          accent,
        );
      case InkIconKind.reservations:
        _shape(
          c,
          Path()
            ..moveTo(2, 5)
            ..lineTo(22, 5)
            ..lineTo(22, 9.5)
            ..arcToPoint(
              const Offset(22, 14.5),
              radius: const Radius.circular(2.5),
              clockwise: false,
            )
            ..lineTo(22, 19)
            ..lineTo(2, 19)
            ..lineTo(2, 14.5)
            ..arcToPoint(
              const Offset(2, 9.5),
              radius: const Radius.circular(2.5),
              clockwise: false,
            )
            ..close(),
          paper,
        );
        _box(c, 6, 8.5, 12, 15.5, 2, accent);
        _stroke(c, 15, 10, 18.5, 10);
        _stroke(c, 15, 14, 17.5, 14);
      case InkIconKind.community:
        void person(double x, double top, double r, Color? head, Color? body) {
          final y = top + r;
          _shape(
            c,
            Path()
              ..moveTo(x - r * 1.75, 21)
              ..cubicTo(
                x - r * 1.75,
                y + r * 0.6,
                x + r * 1.75,
                y + r * 0.6,
                x + r * 1.75,
                21,
              )
              ..close(),
            body,
          );
          _circle(c, x, y, r, head);
        }

        person(5.8, 7.5, 2.7, paper, paper);
        person(18.2, 7.5, 2.7, paper, paper);
        person(12, 2.5, 3.8, paper, accent);
      case InkIconKind.calendar:
        _box(c, 2.5, 4.5, 21.5, 21.5, 4, paper);
        _shape(
          c,
          Path()..addRRect(
            RRect.fromLTRBAndCorners(
              2.5,
              4.5,
              21.5,
              10,
              topLeft: const Radius.circular(4),
              topRight: const Radius.circular(4),
            ),
          ),
          accent,
        );
        _stroke(c, 8, 2.3, 8, 6.3);
        _stroke(c, 16, 2.3, 16, 6.3);
        for (final (x, y) in [
          (7.5, 14.0),
          (12.0, 14.0),
          (16.5, 14.0),
          (7.5, 17.8),
          (12.0, 17.8),
        ]) {
          _dot(c, x, y, 1.1);
        }
      case InkIconKind.settings:
        final gear = Path();
        for (var i = 0; i < 32; i++) {
          final r = (i ~/ 2).isEven ? 10.6 : 8.2;
          final a = (i - 0.5) * math.pi / 16;
          final p = Offset(12 + r * math.cos(a), 12 + r * math.sin(a));
          i == 0 ? gear.moveTo(p.dx, p.dy) : gear.lineTo(p.dx, p.dy);
        }
        gear.close();
        _shape(c, gear, accent);
        _circle(c, 12, 12, 3.6, paper);
      case InkIconKind.support:
        c.drawArc(
          const Rect.fromLTRB(3.5, 2.5, 20.5, 20),
          math.pi,
          math.pi,
          false,
          _line,
        );
        _box(c, 2.5, 10.5, 7.5, 18.5, 2.3, accent);
        _box(c, 16.5, 10.5, 21.5, 18.5, 2.3, accent);
        c.drawPath(
          Path()
            ..moveTo(19, 18.5)
            ..quadraticBezierTo(19, 21.5, 14, 21.5),
          _line,
        );
        _box(c, 10, 20, 14.5, 23, 1.5, paper);
    }
  }

  @override
  bool shouldRepaint(_InkPainter old) =>
      old.kind != kind ||
      old.ink != ink ||
      old.paper != paper ||
      old.accent != accent;
}
