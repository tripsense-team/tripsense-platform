import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/design/app_tokens.dart';
import 'app_icons.dart';

/// What an empty screen is about; each has its own drawing.
enum EmptyArtKind {
  saved,
  chat,
  notifications,
  search,
  trips,
  ticket,
  route,
  waiting,
  hotel,
  restaurant,
  rental,
  community,
}

/// The drawing that matches the icon a screen names for its empty state.
EmptyArtKind emptyArtFor(IconData icon) {
  if (icon == AppIcons.buildingsFill) return EmptyArtKind.hotel;
  if (icon == AppIcons.forkKnifeFill) return EmptyArtKind.restaurant;
  if (icon == AppIcons.motorcycle) return EmptyArtKind.rental;
  if (icon == AppIcons.bookmarkSimple || icon == AppIcons.folderSimple) {
    return EmptyArtKind.saved;
  }
  if (icon == AppIcons.chatCircle || icon == AppIcons.chatsCircle) {
    return EmptyArtKind.chat;
  }
  if (icon == AppIcons.bell) return EmptyArtKind.notifications;
  if (icon == AppIcons.magnifyingGlass ||
      icon == AppIcons.userFocus ||
      icon == AppIcons.forkKnife ||
      icon == AppIcons.buildings) {
    return EmptyArtKind.search;
  }
  if (icon == AppIcons.suitcaseRolling || icon == AppIcons.motorcycle) {
    return EmptyArtKind.trips;
  }
  if (icon == AppIcons.clockCounterClockwise ||
      icon == AppIcons.personSimpleHike) {
    return EmptyArtKind.route;
  }
  if (icon == AppIcons.hourglass ||
      icon == AppIcons.linkBreak ||
      icon == AppIcons.shieldCheck) {
    return EmptyArtKind.waiting;
  }
  return EmptyArtKind.ticket;
}

/// Ink-outline spot drawing on a soft orange blob. Decorative: the message
/// under it carries the meaning.
class EmptyArt extends StatelessWidget {
  const EmptyArt(this.kind, {super.key, this.width = 168, this.stroke = 2.5});

  final EmptyArtKind kind;
  final double width;

  /// Outline width in the drawing's own 168x128 units; small sizes want more.
  final double stroke;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(width, width * 128 / 168),
        painter: _EmptyPainter(
          kind: kind,
          stroke: stroke,
          ink: colors.foreground,
          paper: colors.card,
          accent: AppColors.light.brand,
          soft: colors.brandSoft,
        ),
      ),
    );
  }
}

class _EmptyPainter extends CustomPainter {
  const _EmptyPainter({
    required this.kind,
    required this.ink,
    required this.paper,
    required this.accent,
    required this.soft,
    required this.stroke,
  });

  final double stroke;
  final EmptyArtKind kind;
  final Color ink;
  final Color paper;
  final Color accent;
  final Color soft;

  Paint get _line => Paint()
    ..color = ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  /// A filled shape with its outline.
  void _shape(Canvas c, Path path, Color fill) {
    c.drawPath(path, Paint()..color = fill);
    c.drawPath(path, _line);
  }

  void _box(Canvas c, Rect r, double radius, Color fill) => _shape(
    c,
    Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(radius))),
    fill,
  );

  void _circle(Canvas c, Offset o, double r, Color fill) =>
      _shape(c, Path()..addOval(Rect.fromCircle(center: o, radius: r)), fill);

  void _dashed(Canvas c, Path path) {
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 10) {
        c.drawPath(
          metric.extractPath(d, math.min(d + 4, metric.length)),
          _line,
        );
      }
    }
  }

  void _heart(Canvas c, Offset o, double s, Color fill) {
    final path = Path()
      ..moveTo(o.dx, o.dy + s * 0.9)
      ..cubicTo(
        o.dx - s * 1.6,
        o.dy,
        o.dx - s * 0.7,
        o.dy - s,
        o.dx,
        o.dy - s * 0.3,
      )
      ..cubicTo(
        o.dx + s * 0.7,
        o.dy - s,
        o.dx + s * 1.6,
        o.dy,
        o.dx,
        o.dy + s * 0.9,
      )
      ..close();
    _shape(c, path, fill);
  }

  void _pin(Canvas c, Offset tip, double r, Color fill) {
    final head = Offset(tip.dx, tip.dy - r * 2);
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..quadraticBezierTo(
        tip.dx - r * 1.3,
        head.dy + r * 0.8,
        head.dx - r,
        head.dy,
      )
      ..arcToPoint(Offset(head.dx + r, head.dy), radius: Radius.circular(r))
      ..quadraticBezierTo(tip.dx + r * 1.3, head.dy + r * 0.8, tip.dx, tip.dy)
      ..close();
    _shape(c, path, fill);
    _circle(c, head, r * 0.35, paper);
  }

  /// A folded three-panel map.
  void _map(Canvas c) {
    final map = Path()
      ..moveTo(34, 46)
      ..lineTo(66, 36)
      ..lineTo(102, 46)
      ..lineTo(134, 36)
      ..lineTo(134, 98)
      ..lineTo(102, 108)
      ..lineTo(66, 98)
      ..lineTo(34, 108)
      ..close();
    _shape(c, map, paper);
    c.drawLine(const Offset(66, 36), const Offset(66, 98), _line);
    c.drawLine(const Offset(102, 46), const Offset(102, 108), _line);
  }

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 168);
    // The blob every drawing sits on.
    final blob = Path()
      ..moveTo(24, 78)
      ..cubicTo(12, 34, 58, 8, 94, 16)
      ..cubicTo(142, 18, 166, 54, 150, 88)
      ..cubicTo(138, 122, 92, 124, 66, 116)
      ..cubicTo(40, 114, 30, 100, 24, 78)
      ..close();
    c.drawPath(blob, Paint()..color = soft);
    c.drawLine(const Offset(30, 118), const Offset(138, 118), _line);

    switch (kind) {
      case EmptyArtKind.saved:
        _map(c);
        _dashed(
          c,
          Path()
            ..moveTo(48, 90)
            ..quadraticBezierTo(70, 62, 92, 76),
        );
        _heart(c, const Offset(116, 46), 18, accent);
      case EmptyArtKind.chat:
        final left = Path()
          ..addRRect(
            RRect.fromLTRBR(28, 30, 104, 80, const Radius.circular(18)),
          );
        _shape(c, left, paper);
        _shape(
          c,
          Path()
            ..moveTo(44, 79)
            ..lineTo(40, 96)
            ..lineTo(62, 80),
          paper,
        );
        for (final x in [50.0, 66.0, 82.0]) {
          c.drawCircle(Offset(x, 55), 3.5, Paint()..color = ink);
        }
        _box(c, const Rect.fromLTRB(78, 66, 142, 106), 16, accent);
        c.drawArc(
          const Rect.fromLTRB(96, 72, 124, 96),
          0.4,
          math.pi - 0.8,
          false,
          _line..color = Colors.white,
        );
      case EmptyArtKind.notifications:
        final bell = Path()
          ..moveTo(54, 92)
          ..quadraticBezierTo(64, 84, 64, 62)
          ..cubicTo(64, 30, 108, 30, 108, 62)
          ..quadraticBezierTo(108, 84, 118, 92)
          ..close();
        _shape(c, bell, accent);
        _circle(c, const Offset(86, 34), 6, paper);
        c.drawArc(
          const Rect.fromLTRB(76, 90, 96, 108),
          0,
          math.pi,
          false,
          _line,
        );
        for (final (a, b) in [
          (const Offset(44, 50), const Offset(34, 44)),
          (const Offset(42, 66), const Offset(30, 66)),
          (const Offset(128, 50), const Offset(138, 44)),
          (const Offset(130, 66), const Offset(142, 66)),
        ]) {
          c.drawLine(a, b, _line);
        }
      case EmptyArtKind.search:
        _map(c);
        _circle(c, const Offset(96, 62), 28, paper);
        _circle(c, const Offset(96, 62), 19, soft);
        _pin(c, const Offset(96, 76), 9, accent);
        c.drawLine(
          const Offset(116, 83),
          const Offset(138, 105),
          _line..strokeWidth = 8,
        );
      case EmptyArtKind.trips:
        _box(c, const Rect.fromLTRB(68, 20, 100, 46), 8, soft);
        _box(c, const Rect.fromLTRB(44, 40, 124, 108), 14, accent);
        c.drawLine(const Offset(64, 42), const Offset(64, 106), _line);
        c.drawLine(const Offset(104, 42), const Offset(104, 106), _line);
        _circle(c, const Offset(84, 72), 13, paper);
        _pin(c, const Offset(84, 81), 5.5, soft);
        _circle(c, const Offset(60, 113), 5, paper);
        _circle(c, const Offset(108, 113), 5, paper);
      case EmptyArtKind.ticket:
        c.save();
        c.translate(84, 70);
        c.rotate(-0.1);
        final ticket = Path()
          ..moveTo(-58, -32)
          ..lineTo(58, -32)
          ..lineTo(58, -8)
          ..arcToPoint(
            const Offset(58, 8),
            radius: const Radius.circular(8),
            clockwise: false,
          )
          ..lineTo(58, 32)
          ..lineTo(-58, 32)
          ..lineTo(-58, 8)
          ..arcToPoint(
            const Offset(-58, -8),
            radius: const Radius.circular(8),
            clockwise: false,
          )
          ..close();
        _shape(c, ticket, paper);
        _box(c, const Rect.fromLTRB(-46, -20, -8, 20), 8, accent);
        c.drawLine(const Offset(4, -12), const Offset(42, -12), _line);
        c.drawLine(const Offset(4, 2), const Offset(34, 2), _line);
        _dashed(
          c,
          Path()
            ..moveTo(4, 18)
            ..lineTo(46, 18),
        );
        c.restore();
      case EmptyArtKind.route:
        _dashed(
          c,
          Path()
            ..moveTo(48, 98)
            ..cubicTo(86, 104, 40, 56, 84, 58)
            ..cubicTo(112, 60, 96, 80, 122, 70),
        );
        _pin(c, const Offset(46, 100), 13, paper);
        _pin(c, const Offset(124, 70), 18, accent);
      case EmptyArtKind.waiting:
        c.drawLine(const Offset(84, 36), const Offset(84, 118), _line);
        final right = Path()
          ..moveTo(60, 36)
          ..lineTo(118, 36)
          ..lineTo(132, 49)
          ..lineTo(118, 62)
          ..lineTo(60, 62)
          ..close();
        _shape(c, right, accent);
        final left = Path()
          ..moveTo(108, 70)
          ..lineTo(52, 70)
          ..lineTo(38, 83)
          ..lineTo(52, 96)
          ..lineTo(108, 96)
          ..close();
        _shape(c, left, paper);
      case EmptyArtKind.hotel:
        _box(c, const Rect.fromLTRB(46, 28, 122, 118), 10, paper);
        for (final y in [44.0, 68.0]) {
          for (final x in [60.0, 92.0]) {
            _box(c, Rect.fromLTWH(x, y, 16, 14), 4, soft);
          }
        }
        _box(c, const Rect.fromLTRB(70, 92, 98, 118), 8, accent);
        _box(c, const Rect.fromLTRB(60, 10, 108, 30), 10, accent);
      case EmptyArtKind.restaurant:
        for (final x in [66.0, 84.0, 102.0]) {
          c.drawPath(
            Path()
              ..moveTo(x, 50)
              ..cubicTo(x - 12, 38, x + 12, 28, x, 14),
            _line,
          );
        }
        final bowl = Path()
          ..moveTo(32, 62)
          ..lineTo(136, 62)
          ..cubicTo(134, 122, 34, 122, 32, 62)
          ..close();
        _shape(c, bowl, accent);
        _box(c, const Rect.fromLTRB(28, 56, 140, 70), 7, paper);
      case EmptyArtKind.rental:
        final body = Path()
          ..moveTo(48, 92)
          ..lineTo(52, 66)
          ..lineTo(96, 66)
          ..lineTo(102, 90)
          ..lineTo(118, 90)
          ..lineTo(112, 34)
          ..lineTo(124, 34)
          ..lineTo(134, 98)
          ..lineTo(48, 100)
          ..close();
        _shape(c, body, accent);
        _box(c, const Rect.fromLTRB(46, 48, 98, 66), 9, paper);
        c.drawLine(
          const Offset(98, 28),
          const Offset(126, 28),
          _line..strokeWidth = stroke * 2,
        );
        _circle(c, const Offset(50, 101), 17, paper);
        _circle(c, const Offset(50, 101), 5, soft);
        _circle(c, const Offset(128, 101), 17, paper);
        _circle(c, const Offset(128, 101), 5, soft);
      case EmptyArtKind.community:
        void person(double x, double top, double r, Color fill) {
          final y = top + r;
          _shape(
            c,
            Path()
              ..moveTo(x - r * 1.75, 118)
              ..lineTo(x - r * 1.75, y + r * 2.6)
              ..cubicTo(
                x - r * 1.75,
                y + r * 0.7,
                x + r * 1.75,
                y + r * 0.7,
                x + r * 1.75,
                y + r * 2.6,
              )
              ..lineTo(x + r * 1.75, 118)
              ..close(),
            fill,
          );
          _circle(c, Offset(x, y), r, paper);
        }
        person(46, 46, 16, soft);
        person(122, 46, 16, soft);
        person(84, 20, 21, accent);
    }
  }

  @override
  bool shouldRepaint(_EmptyPainter old) =>
      old.kind != kind ||
      old.stroke != stroke ||
      old.ink != ink ||
      old.paper != paper;
}
