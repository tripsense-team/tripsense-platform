import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../../core/config/app_config.dart';
import '../../../core/ui/app_icons.dart';
import '../../places/domain/place.dart';
import '../../trips/domain/trips.dart' show ItineraryItemType;
import '../domain/glide.dart';
import '../domain/live_location.dart';
import '../domain/live_location_logic.dart';
import '../domain/trip_pins.dart';

/// Everything the group map needs; free of MapLibre types so tests can swap it.
class LiveMapData {
  const LiveMapData({
    required this.members,
    required this.meetup,
    required this.youLabel,
    required this.selectedUserId,
    required this.pickMode,
    required this.pickedPoint,
    required this.focus,
    required this.onSelectMember,
    required this.onPick,
    this.routeLines = const [],
    this.followUserId,
    this.fitNonce = 0,
    this.places = const [],
    this.placesFocusKey,
    this.onSelectPlace,
    this.center = const GeoPoint(16.0544, 108.2022),
  });

  final List<MemberView> members;
  final LiveMeetup? meetup;

  /// The way of each member to the flag, drawn under the markers.
  final List<RouteLine> routeLines;
  final String youLabel;
  final String? selectedUserId;

  /// The camera keeps this member centred as they move.
  final String? followUserId;

  /// Changes every time the whole group should be brought back into view.
  final int fitNonce;

  /// Itinerary places, drawn under everything that is about people.
  final List<TripPin> places;

  /// Set when the traveler picked days: the camera then shows those places.
  final String? placesFocusKey;
  final ValueChanged<String>? onSelectPlace;

  /// While true a tap on the map picks a point for the flag.
  final bool pickMode;
  final GeoPoint? pickedPoint;

  /// Move the camera here when [LiveFocus.nonce] changes.
  final LiveFocus? focus;
  final ValueChanged<String> onSelectMember;
  final ValueChanged<GeoPoint> onPick;
  final GeoPoint center;
}

class LiveFocus {
  const LiveFocus(this.point, this.nonce);

  final GeoPoint point;
  final int nonce;
}

typedef LiveMapBuilder =
    Widget Function(BuildContext context, LiveMapData data);

/// Overridable in widget tests (platform views do not run under `flutter test`).
final liveMapBuilderProvider = Provider<LiveMapBuilder>(
  (ref) =>
      (context, data) => MapLibreLiveMap(
        key: const Key('live-maplibre-map'),
        data: data,
        styleString: _styleFor(ref.read(appConfigProvider)),
      ),
);

const _fallbackStyle = {
  'version': 8,
  'sources': {
    'map-tiles': {
      'type': 'raster',
      'tiles': [
        'https://a.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png',
        'https://b.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png',
      ],
      'tileSize': 256,
      'attribution': '© OpenStreetMap © CARTO',
    },
  },
  'layers': [
    {
      'id': 'map-tiles-layer',
      'type': 'raster',
      'source': 'map-tiles',
      'minzoom': 0,
      'maxzoom': 20,
    },
  ],
};

String _styleFor(AppConfig config) =>
    config.mapStyleUrl ?? jsonEncode(_fallbackStyle);

// ---------------------------------------------------------------- marker images

/// How many device pixels one logical pixel of a marker image has.
const _imageScale = 3.0;

/// Look of one member marker. Two members with equal specs share one image.
class MemberMarkerSpec {
  const MemberMarkerSpec({
    required this.color,
    required this.initial,
    required this.label,
    required this.isSelf,
    required this.stale,
    required this.headingDeg,
    this.moving = true,
    this.compact = false,
  });

  /// The smaller pin without a name, for a map zoomed far out.
  final bool compact;

  /// False draws the arrow faded: the way they were last heading.
  final bool moving;

  final int color;
  final String initial;
  final String label;
  final bool isSelf;
  final bool stale;

  /// Arrow direction in degrees clockwise from north; null draws no arrow.
  final int? headingDeg;

  String get key =>
      'm|$color|$initial|$label|$isSelf|$stale|${headingDeg ?? '-'}|$moving'
      '|$compact';
}

const _markerWidth = 160.0;
const _markerHeight = 180.0;

/// Below this zoom the pins shrink and drop their names.
const _compactBelowZoom = 13.0;

/// A teardrop pin whose tip is the exact centre of the image, so the symbol is
/// anchored there: initial in the head, heading on a badge, name underneath.
Future<Uint8List> renderMemberMarker(MemberMarkerSpec spec) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(_imageScale);
  const tip = Offset(_markerWidth / 2, _markerHeight / 2);
  final radius = spec.compact
      ? (spec.isSelf ? 21.0 : 18.0)
      : (spec.isSelf ? 29.0 : 26.0);
  final head = tip.translate(0, -radius * 1.55);
  final color = Color(spec.color);

  if (spec.stale) {
    canvas.saveLayer(
      const Rect.fromLTWH(0, 0, _markerWidth, _markerHeight),
      Paint()..color = const Color(0x8CFFFFFF),
    );
  }

  // Your own spot glows on the ground; everyone gets a soft shadow there.
  if (spec.isSelf) {
    canvas.drawCircle(
      tip,
      radius * 0.72,
      Paint()..color = color.withValues(alpha: 0.24),
    );
  }
  canvas.drawOval(
    Rect.fromCenter(center: tip, width: radius * 0.9, height: radius * 0.34),
    Paint()
      ..color = const Color(0x55000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
  );

  // The straight sides leave the tip and meet the head where they touch it.
  final touch = math.acos(radius / (tip.dy - head.dy));
  final pin = Path()
    ..moveTo(tip.dx, tip.dy)
    ..arcTo(
      Rect.fromCircle(center: head, radius: radius),
      math.pi / 2 + touch,
      2 * (math.pi - touch),
      false,
    )
    ..close();
  canvas.drawShadow(pin, Colors.black, 4, false);
  canvas.drawPath(
    pin,
    Paint()
      ..shader = ui.Gradient.linear(head.translate(0, -radius), tip, [
        Color.lerp(color, Colors.white, 0.18)!,
        color,
      ]),
  );
  canvas.drawPath(
    pin,
    Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = spec.isSelf ? 3.5 : 2.5
      ..strokeJoin = StrokeJoin.round,
  );
  canvas.drawCircle(head, radius * 0.7, Paint()..color = Colors.white);

  final initial = _paint(
    spec.initial,
    TextStyle(
      color: color,
      fontSize: radius * 0.92,
      fontWeight: FontWeight.w900,
      fontFamily: 'Nunito',
    ),
    maxWidth: radius * 2,
  );
  initial.paint(canvas, head - Offset(initial.width / 2, initial.height / 2));

  final heading = spec.headingDeg;
  if (heading != null) {
    final size = radius * 0.44;
    final badge = head.translate(radius * 0.82, -radius * 0.72);
    canvas.drawCircle(
      badge,
      size + 1.5,
      Paint()
        ..color = const Color(0x40000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawCircle(badge, size + 1, Paint()..color = Colors.white);
    canvas.save();
    canvas.translate(badge.dx, badge.dy);
    canvas.rotate(heading * math.pi / 180);
    canvas.drawPath(
      Path()
        ..moveTo(0, -size * 0.82)
        ..lineTo(size * 0.62, size * 0.66)
        ..lineTo(0, size * 0.3)
        ..lineTo(-size * 0.62, size * 0.66)
        ..close(),
      // Faded when standing still: the way they were last heading.
      Paint()..color = color.withValues(alpha: spec.moving ? 1 : 0.45),
    );
    canvas.restore();
  }

  if (!spec.compact && spec.label.isNotEmpty) {
    final name = _paint(
      spec.label,
      TextStyle(
        color: spec.isSelf ? Colors.white : const Color(0xFF1F2937),
        fontSize: 14,
        fontWeight: FontWeight.w800,
        fontFamily: 'Nunito',
      ),
      maxWidth: 130,
    );
    final top = tip.dy + (spec.isSelf ? radius * 0.72 + 2 : 8);
    final pill = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(tip.dx, top + name.height / 2 + 3),
        width: name.width + 18,
        height: name.height + 6,
      ),
      const Radius.circular(14),
    );
    canvas.drawShadow(Path()..addRRect(pill), Colors.black, 2, false);
    canvas.drawRRect(pill, Paint()..color = spec.isSelf ? color : Colors.white);
    name.paint(canvas, Offset(tip.dx - name.width / 2, top + 3));
  }

  if (spec.stale) canvas.restore();
  return _png(recorder, _markerWidth, _markerHeight);
}

const _pinHeight = 44.0;
const _pinTail = 8.0;
const _pinMargin = 6.0;

/// What the circle of a place pin says it is.
(Color, IconData) _pinLook(TripPin pin) {
  if (pin.isCafe) return (const Color(0xFFD9730D), AppIcons.coffee);
  return switch (pin.type) {
    ItineraryItemType.meal => (const Color(0xFFF76707), AppIcons.forkKnife),
    ItineraryItemType.hotel => (const Color(0xFF8D5A3B), AppIcons.bed),
    ItineraryItemType.activity => (const Color(0xFF12B886), AppIcons.ticket),
    _ => (const Color(0xFF12B886), AppIcons.globeHemisphereEast),
  };
}

/// A named card pointing at the place: what it is, its position in the day (on
/// a badge in the day's colour), its name and its rating.
Future<Uint8List> renderPlacePin(TripPin pin) async {
  final name = _paint(
    pin.title,
    const TextStyle(
      color: Color(0xFF1F2937),
      fontSize: 14,
      fontWeight: FontWeight.w800,
      fontFamily: 'Nunito',
    ),
    maxWidth: 120,
  );
  final rating = pin.rating == null
      ? null
      : _paint(
          '★${pin.rating!.toStringAsFixed(1)}',
          const TextStyle(
            color: Color(0xFFF59F00),
            fontSize: 13,
            fontWeight: FontWeight.w800,
            fontFamily: 'Nunito',
          ),
          maxWidth: 50,
        );
  const circle = 32.0;
  final cardWidth =
      6 +
      circle +
      8 +
      name.width +
      (rating == null ? 0 : rating.width + 6) +
      14;
  final width = cardWidth + _pinMargin * 2;
  const height = _pinMargin + _pinHeight + _pinTail;

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(_imageScale);
  final card = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(_pinMargin, _pinMargin, cardWidth, _pinHeight),
        const Radius.circular(_pinHeight / 2),
      ),
    )
    ..addPath(
      Path()
        ..moveTo(width / 2 - 8, _pinMargin + _pinHeight - 1)
        ..lineTo(width / 2, height)
        ..lineTo(width / 2 + 8, _pinMargin + _pinHeight - 1)
        ..close(),
      Offset.zero,
    );
  canvas.drawShadow(card, Colors.black, 3, false);
  canvas.drawPath(card, Paint()..color = Colors.white);

  final (color, icon) = _pinLook(pin);
  const middle = _pinMargin + _pinHeight / 2;
  final centre = Offset(_pinMargin + 6 + circle / 2, middle);
  canvas.drawCircle(centre, circle / 2, Paint()..color = color);
  final glyph = TextPainter(
    textDirection: TextDirection.ltr,
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
      ),
    ),
  )..layout();
  glyph.paint(canvas, centre - Offset(glyph.width / 2, glyph.height / 2));

  const badge = Offset(_pinMargin + 8, _pinMargin + 7);
  canvas.drawCircle(badge, 11, Paint()..color = Colors.white);
  canvas.drawCircle(
    badge,
    9.5,
    Paint()..color = Color(dayColor(pin.dayNumber)),
  );
  final order = _paint(
    '${pin.order}',
    const TextStyle(
      color: Colors.white,
      fontSize: 11.5,
      fontWeight: FontWeight.w800,
      fontFamily: 'Nunito',
    ),
    maxWidth: 18,
  );
  order.paint(canvas, badge - Offset(order.width / 2, order.height / 2));

  var left = _pinMargin + 6 + circle + 8;
  name.paint(canvas, Offset(left, middle - name.height / 2));
  left += name.width + 6;
  rating?.paint(canvas, Offset(left, middle - rating.height / 2));
  return _png(recorder, width, height);
}

const _flagWidth = 140.0;
const _flagHeight = 116.0;

/// The flag's foot is the bottom centre of the image (anchor "bottom").
Future<Uint8List> renderFlagMarker(String? label) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(_imageScale);
  const orange = Color(0xFFE8590C);
  const foot = Offset(_flagWidth / 2, _flagHeight - 4);

  canvas.drawLine(
    foot,
    foot.translate(0, -56),
    Paint()
      ..color = const Color(0xFF374151)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawPath(
    Path()
      ..moveTo(foot.dx + 2, foot.dy - 56)
      ..lineTo(foot.dx + 34, foot.dy - 48)
      ..lineTo(foot.dx + 2, foot.dy - 28)
      ..close(),
    Paint()..color = orange,
  );
  canvas.drawCircle(foot, 4, Paint()..color = const Color(0xFF374151));

  if (label != null && label.isNotEmpty) {
    final text = _paint(
      label,
      const TextStyle(
        color: Colors.white,
        fontSize: 12.5,
        fontWeight: FontWeight.w800,
        fontFamily: 'Nunito',
      ),
      maxWidth: 120,
    );
    final box = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(_flagWidth / 2, 12),
        width: text.width + 18,
        height: text.height + 6,
      ),
      const Radius.circular(12),
    );
    canvas.drawRRect(box, Paint()..color = orange);
    text.paint(
      canvas,
      Offset(_flagWidth / 2 - text.width / 2, 12 - text.height / 2),
    );
  }
  return _png(recorder, _flagWidth, _flagHeight);
}

TextPainter _paint(String text, TextStyle style, {required double maxWidth}) =>
    TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);

Future<Uint8List> _png(ui.PictureRecorder recorder, double w, double h) async {
  final image = await recorder.endRecording().toImage(
    (w * _imageScale).round(),
    (h * _imageScale).round(),
  );
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

// ---------------------------------------------------------------- the map

class MapLibreLiveMap extends StatefulWidget {
  const MapLibreLiveMap({
    super.key,
    required this.data,
    required this.styleString,
  });

  final LiveMapData data;
  final String styleString;

  @override
  State<MapLibreLiveMap> createState() => _MapLibreLiveMapState();
}

class _MapLibreLiveMapState extends State<MapLibreLiveMap> {
  MapLibreMapController? _controller;
  bool _styleLoaded = false;
  bool _syncing = false;
  bool _dirty = false;
  bool _fitted = false;
  String? _fittedPlaces;
  final _registered = <String>{};
  Circle? _pick;
  final _symbols = <String, (Symbol, SymbolOptions)>{};
  final _glides = <String, Glide>{};
  final _lines = <String, Line>{};
  Timer? _glideTimer;
  bool _gliding = false;
  bool _compact = false;

  /// Swaps between small and full pins when the zoom crosses the line.
  void _onCameraIdle() {
    final zoom = _controller?.cameraPosition?.zoom;
    if (zoom == null) return;
    final compact = zoom < _compactBelowZoom;
    if (compact == _compact) return;
    _compact = compact;
    unawaited(_sync());
  }

  @override
  void dispose() {
    _glideTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(MapLibreLiveMap old) {
    super.didUpdateWidget(old);
    final data = widget.data;
    unawaited(_sync());
    if (data.selectedUserId != old.data.selectedUserId &&
        data.selectedUserId != null) {
      final member = data.members
          .where((m) => m.userId == data.selectedUserId)
          .firstOrNull;
      if (member != null) _flyTo(GeoPoint(member.lat, member.lng));
    }
    if (data.focus != null && data.focus?.nonce != old.data.focus?.nonce) {
      _flyTo(data.focus!.point);
    }
    _follow(old.data);
    final controller = _controller;
    if (data.fitNonce != old.data.fitNonce &&
        controller != null &&
        (data.members.isNotEmpty || data.meetup != null)) {
      unawaited(_fit(controller, data));
    }
  }

  /// Keeps the camera on the followed member whenever their dot moves.
  void _follow(LiveMapData old) {
    final id = widget.data.followUserId;
    final controller = _controller;
    if (id == null || controller == null) return;
    final now = widget.data.members.where((m) => m.userId == id).firstOrNull;
    if (now == null) return;
    final before = old.followUserId == id
        ? old.members.where((m) => m.userId == id).firstOrNull
        : null;
    if (before != null && before.lat == now.lat && before.lng == now.lng) {
      return;
    }
    final zoom = math.max(controller.cameraPosition?.zoom ?? 12, 15.0);
    unawaited(
      controller.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(now.lat, now.lng), zoom),
        duration: const Duration(milliseconds: 600),
      ),
    );
  }

  Future<void> _flyTo(GeoPoint point) async {
    final controller = _controller;
    if (controller == null) return;
    final zoom = math.max(controller.cameraPosition?.zoom ?? 12, 15.0);
    await controller.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(point.lat, point.lng), zoom),
      duration: const Duration(milliseconds: 500),
    );
  }

  void _onCreated(MapLibreMapController controller) {
    _controller = controller;
    controller.onSymbolTapped.add((symbol) {
      final id = symbol.data?['id'];
      if (id is! String) return;
      if (id.startsWith('place:')) {
        widget.data.onSelectPlace?.call(id.substring(6));
      } else {
        widget.data.onSelectMember(id);
      }
    });
  }

  void _onStyleLoaded() {
    _styleLoaded = true;
    // A new style starts empty.
    _registered.clear();
    _symbols.clear();
    _glides.clear();
    _lines.clear();
    unawaited(_showAllMarkers().then((_) => _sync()));
  }

  /// The map hides markers that collide unless told not to; every person and
  /// place must stay visible.
  Future<void> _showAllMarkers() async {
    final controller = _controller;
    if (controller == null) return;
    await controller.setSymbolIconAllowOverlap(true);
    await controller.setSymbolIconIgnorePlacement(true);
  }

  Future<void> _ensureImage(
    String key,
    Future<Uint8List> Function() render,
  ) async {
    if (_registered.contains(key)) return;
    await _controller!.addImage(key, await render());
    _registered.add(key);
  }

  /// Redraws everything; coalesces rapid updates into one trailing pass.
  Future<void> _sync() async {
    final controller = _controller;
    if (controller == null || !_styleLoaded) return;
    if (_syncing) {
      _dirty = true;
      return;
    }
    _syncing = true;
    try {
      do {
        _dirty = false;
        await _draw(controller, widget.data);
      } while (_dirty && mounted);
    } finally {
      _syncing = false;
    }
  }

  Future<void> _draw(MapLibreMapController controller, LiveMapData data) async {
    final wanted = <String, SymbolOptions>{};
    final gliding = <String>{};
    // Android and iOS both draw a map image one pixel per device pixel, so
    // scale it to logical size.
    final density = MediaQuery.devicePixelRatioOf(context);
    final baseSize = density / _imageScale;

    for (final pin in data.places) {
      final key =
          'p|${pin.dayNumber}|${pin.order}|${pin.type.name}|'
          '${pin.rating}|${pin.isCafe}|${pin.title}';
      await _ensureImage(key, () => renderPlacePin(pin));
      wanted['place:${pin.itemId}'] = SymbolOptions(
        geometry: LatLng(pin.point.lat, pin.point.lng),
        iconImage: key,
        iconSize: baseSize,
        iconAnchor: 'bottom',
        zIndex: 0,
      );
    }

    for (final member in data.members) {
      final spec = MemberMarkerSpec(
        color: member.color,
        initial: member.initial,
        label: member.isSelf ? data.youLabel : member.name,
        isSelf: member.isSelf,
        stale: member.stale,
        headingDeg: member.headingDeg == null
            ? null
            : ((member.headingDeg! / 15).round() * 15) % 360,
        moving: member.movement == Movement.moving,
        compact: _compact && member.userId != data.selectedUserId,
      );
      await _ensureImage(spec.key, () => renderMemberMarker(spec));
      wanted[member.userId] = SymbolOptions(
        geometry: LatLng(member.lat, member.lng),
        iconImage: spec.key,
        iconSize: baseSize * (member.userId == data.selectedUserId ? 1.18 : 1),
        iconAnchor: 'center',
        zIndex: member.isSelf ? 3 : 2,
      );
      gliding.add(member.userId);
    }

    final meetup = data.meetup;
    if (meetup != null) {
      final key = 'f|${meetup.label ?? ''}';
      await _ensureImage(key, () => renderFlagMarker(meetup.label));
      wanted['meetup'] = SymbolOptions(
        geometry: LatLng(meetup.lat, meetup.lng),
        iconImage: key,
        iconSize: baseSize,
        iconAnchor: 'bottom',
        zIndex: 1,
      );
    }

    await _drawRoutes(controller, data.routeLines);
    await _syncSymbols(controller, wanted, gliding, {
      for (final m in data.members)
        if (m.isSelf) m.userId,
    });

    final picked = data.pickedPoint;
    if (_pick != null) {
      await controller.removeCircle(_pick!);
      _pick = null;
    }
    if (picked != null) {
      _pick = await controller.addCircle(
        CircleOptions(
          geometry: LatLng(picked.lat, picked.lng),
          circleRadius: 9,
          circleColor: '#E8590C',
          circleOpacity: 0.3,
          circleStrokeColor: '#E8590C',
          circleStrokeWidth: 3,
        ),
      );
    }

    if (!_fitted && (data.members.isNotEmpty || meetup != null)) {
      _fitted = true;
      await _fit(controller, data);
    }

    // Places arrive after the choice was made, so show them once they are here.
    final focusKey = data.placesFocusKey;
    if (focusKey != null &&
        focusKey != _fittedPlaces &&
        data.places.isNotEmpty) {
      _fittedPlaces = focusKey;
      await _fit(controller, data, withPlaces: true);
    }
  }

  /// Changes only what differs, so markers do not blink and members can slide.
  Future<void> _syncSymbols(
    MapLibreMapController controller,
    Map<String, SymbolOptions> wanted,
    Set<String> gliding,
    Set<String> selfIds,
  ) async {
    for (final id in _symbols.keys.toList()) {
      if (wanted.containsKey(id)) continue;
      await controller.removeSymbol(_symbols.remove(id)!.$1);
      _glides.remove(id);
    }
    final now = DateTime.now();
    for (final MapEntry(key: id, value: options) in wanted.entries) {
      final point = (
        lat: options.geometry!.latitude,
        lng: options.geometry!.longitude,
      );
      final drawn = _symbols[id];
      if (drawn == null) {
        if (gliding.contains(id)) _glides[id] = Glide(point);
        final symbol = await controller.addSymbol(options, {'id': id});
        _symbols[id] = (symbol, options);
        continue;
      }
      final (symbol, before) = drawn;
      final glide = _glides[id];
      glide?.moveTo(
        point,
        now,
        Duration(milliseconds: selfIds.contains(id) ? 700 : 2000),
      );
      final looksSame =
          before.iconImage == options.iconImage &&
          before.iconSize == options.iconSize &&
          before.zIndex == options.zIndex;
      if (looksSame && (glide != null || before.geometry == options.geometry)) {
        continue;
      }
      final here = glide?.at(now) ?? point;
      _symbols[id] = (symbol, options);
      await controller.updateSymbol(
        symbol,
        options.copyWith(SymbolOptions(geometry: LatLng(here.lat, here.lng))),
      );
    }
    _animate();
  }

  /// Moves the sliding markers about twelve times a second until they arrive.
  void _animate() {
    if (_glideTimer != null) return;
    final now = DateTime.now();
    if (!_glides.values.any((g) => g.movingAt(now))) return;
    final active = <String>{};
    _glideTimer = Timer.periodic(const Duration(milliseconds: 80), (_) async {
      final controller = _controller;
      if (_gliding || controller == null || !mounted) return;
      _gliding = true;
      try {
        final now = DateTime.now();
        var stillMoving = false;
        for (final MapEntry(key: id, value: glide)
            in _glides.entries.toList()) {
          final moving = glide.movingAt(now);
          stillMoving = stillMoving || moving;
          // One more update after arriving puts the marker exactly there.
          if (!moving && !active.remove(id)) continue;
          if (moving) active.add(id);
          final symbol = _symbols[id]?.$1;
          if (symbol == null) continue;
          final here = glide.at(now);
          await controller.updateSymbol(
            symbol,
            SymbolOptions(geometry: LatLng(here.lat, here.lng)),
          );
        }
        if (!stillMoving && active.isEmpty) {
          _glideTimer?.cancel();
          _glideTimer = null;
        }
      } finally {
        _gliding = false;
      }
    });
  }

  /// Each road route is a white casing with the member's colour on top, moved
  /// into its own lane so shared roads show every line.
  Future<void> _drawRoutes(
    MapLibreMapController controller,
    List<RouteLine> lines,
  ) async {
    final wanted = <String, LineOptions>{};
    for (final line in lines) {
      final geometry = [for (final p in line.points) LatLng(p.lat, p.lng)];
      final extra = line.isSelf ? 1.5 : 0.0;
      wanted['${line.userId}|casing'] = LineOptions(
        geometry: geometry,
        lineColor: '#FFFFFF',
        lineWidth: (line.selected ? 10.0 : 7.0) + extra,
        lineOpacity: line.faded ? 0.3 : 0.9,
        lineOffset: line.offset,
        lineJoin: 'round',
      );
      wanted['${line.userId}|line'] = LineOptions(
        geometry: geometry,
        lineColor: _hex(line.color),
        lineWidth: (line.selected ? 6.0 : 4.0) + extra,
        lineOpacity: line.faded ? 0.35 : 0.95,
        lineOffset: line.offset,
        lineJoin: 'round',
      );
    }
    // The order lines were added in is the order they are painted in.
    if (listEquals(_lines.keys.toList(), wanted.keys.toList())) {
      for (final MapEntry(:key, :value) in wanted.entries) {
        await controller.updateLine(_lines[key]!, value);
      }
      return;
    }
    await controller.clearLines();
    _lines.clear();
    for (final MapEntry(:key, :value) in wanted.entries) {
      _lines[key] = await controller.addLine(value);
    }
  }

  Future<void> _fit(
    MapLibreMapController controller,
    LiveMapData data, {
    bool withPlaces = false,
  }) {
    final points = <GeoPoint>[
      for (final line in data.routeLines)
        for (final p in line.points) GeoPoint(p.lat, p.lng),
      for (final m in data.members) GeoPoint(m.lat, m.lng),
      if (data.meetup != null) GeoPoint(data.meetup!.lat, data.meetup!.lng),
      if (withPlaces) ...[for (final pin in data.places) pin.point],
    ];
    if (points.isEmpty) return Future.value();
    if (points.length == 1) {
      return controller.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(points.first.lat, points.first.lng),
          15,
        ),
        duration: Duration.zero,
      );
    }
    var south = points.first.lat, north = south;
    var west = points.first.lng, east = west;
    for (final p in points) {
      south = math.min(south, p.lat);
      north = math.max(north, p.lat);
      west = math.min(west, p.lng);
      east = math.max(east, p.lng);
    }
    // Keep clear of the day chips above and the sheet over the bottom, and
    // leave half a place card at the sides.
    final height = context.size?.height ?? 600;
    return controller.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(south, west),
          northeast: LatLng(north, east),
        ),
        left: withPlaces ? 105 : 56,
        top: 130,
        right: withPlaces ? 105 : 56,
        bottom: height * 0.3 + 80,
      ),
      duration: Duration.zero,
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    return MapLibreMap(
      styleString: widget.styleString,
      initialCameraPosition: CameraPosition(
        target: LatLng(data.center.lat, data.center.lng),
        zoom: 12,
      ),
      onMapCreated: _onCreated,
      onStyleLoadedCallback: _onStyleLoaded,
      trackCameraPosition: true,
      onCameraIdle: _onCameraIdle,
      onMapClick: (_, latLng) {
        if (widget.data.pickMode) {
          widget.data.onPick(GeoPoint(latLng.latitude, latLng.longitude));
        }
      },
      compassEnabled: false,
      rotateGesturesEnabled: false,
      tiltGesturesEnabled: false,
    );
  }
}

String _hex(int argb) =>
    '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
