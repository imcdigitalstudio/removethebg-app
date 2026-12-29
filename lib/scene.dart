import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'photo.dart';
import 'theme.dart';

enum Bg { clear, white, color, gradient }

enum Ratio {
  original('Original', null),
  square('Square', 1),
  portrait('4:5', 4 / 5),
  story('Story', 9 / 16),
  wide('16:9', 16 / 9);

  const Ratio(this.label, this.value);
  final String label;
  final double? value;
}

const swatches = [Color(0xFFF5F5F3), Color(0xFFF0FDF4), Color(0xFFEFF6FF), Color(0xFFFEF3C7), Color(0xFFFCE7F3), Color(0xFFE0E7FF), Color(0xFF0B0B0C), Color(0xFF15803D)];
// the website's gradients: Sky, Peach, Mint, Night
const gradients = [
  [Color(0xFFDBE8FF), Color(0xFF9CC1FF)],
  [Color(0xFFFDE3D3), Color(0xFFF3A98D)],
  [Color(0xFFE2F6EC), Color(0xFF9FD9BD)],
  [Color(0xFF1E293B), Color(0xFF475569)],
];

/// How the finished picture looks. The same settings apply to every photo, like on the website.
class Look {
  Bg bg = Bg.clear;
  Color color = swatches.first;
  int gradient = 0;
  Ratio ratio = Ratio.original;
  double fill = 85; // product size, % of the picture
  bool shadow = true;
  bool jpg = false;

  bool get seeThrough => bg == Bg.clear && !jpg;
}

/// Marketplace and social presets, in one tap.
class Preset {
  const Preset(this.name, this.note, this.apply);
  final String name;
  final String note;
  final void Function(Look) apply;
}

final presets = [
  Preset('Amazon', 'White, square, product 85%, JPG', (l) => l
    ..bg = Bg.white
    ..ratio = Ratio.square
    ..fill = 85
    ..shadow = false
    ..jpg = true),
  Preset('eBay', 'White, square, JPG', (l) => l
    ..bg = Bg.white
    ..ratio = Ratio.square
    ..fill = 85
    ..shadow = true
    ..jpg = true),
  Preset('Etsy', 'Soft colour, 4:5, shadow', (l) => l
    ..bg = Bg.color
    ..color = swatches.first
    ..ratio = Ratio.portrait
    ..fill = 78
    ..shadow = true
    ..jpg = true),
  Preset('Shopify', 'White, square, shadow', (l) => l
    ..bg = Bg.white
    ..ratio = Ratio.square
    ..fill = 80
    ..shadow = true
    ..jpg = true),
  Preset('Instagram', 'Gradient, 4:5', (l) => l
    ..bg = Bg.gradient
    ..gradient = 0
    ..ratio = Ratio.portrait
    ..fill = 75
    ..shadow = true
    ..jpg = true),
  Preset('Story', 'Gradient, 9:16', (l) => l
    ..bg = Bg.gradient
    ..gradient = 1
    ..ratio = Ratio.story
    ..fill = 70
    ..shadow = true
    ..jpg = true),
  Preset('Clear PNG', 'See-through, original size', (l) => l
    ..bg = Bg.clear
    ..ratio = Ratio.original
    ..jpg = false),
];

/// The size of the finished picture for this photo and look.
Size sceneSize(Item it, Look l, double longSide) {
  final o = it.original!;
  final ar = l.ratio.value ?? o.width / o.height;
  return ar >= 1 ? Size(longSide, (longSide / ar).roundToDouble()) : Size((longSide * ar).roundToDouble(), longSide);
}

/// Where the whole photo is drawn in the picture, so the product sits in the middle at the chosen size.
Rect photoRect(Item it, Look l, Size s) {
  if (l.ratio.value == null) return Offset.zero & s;
  final o = it.original!;
  final b = it.box.isEmpty ? const Rect.fromLTWH(0, 0, 1, 1) : it.box;
  final bw = b.width * o.width, bh = b.height * o.height;
  final f = l.fill / 100;
  final k = math.min(s.width * f / bw, s.height * f / bh);
  final w = o.width * k, h = o.height * k;
  final cx = s.width / 2 - (b.center.dx * w), cy = s.height / 2 - (b.center.dy * h);
  return Rect.fromLTWH(cx, cy, w, h);
}

/// Draws the picture: background, soft shadow, then the product (photo kept only where the mask is).
void paintScene(Canvas c, Size s, Item it, Look l, {bool checker = false, Stroke? live}) {
  final full = Offset.zero & s;
  switch (l.bg) {
    case Bg.clear:
      if (l.jpg) {
        c.drawRect(full, Paint()..color = Colors.white);
      } else if (checker) {
        Checker(cell: math.max(8, s.shortestSide / 28)).paint(c, s);
      }
    case Bg.white:
      c.drawRect(full, Paint()..color = Colors.white);
    case Bg.color:
      c.drawRect(full, Paint()..color = l.color);
    case Bg.gradient:
      final g = gradients[l.gradient];
      c.drawRect(full, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(s.width, s.height), g));
  }
  final r = photoRect(it, l, s);
  final b = it.box.isEmpty ? const Rect.fromLTWH(0, 0, 1, 1) : it.box;
  if (l.shadow && l.bg != Bg.clear) {
    final px = Rect.fromLTRB(r.left + b.left * r.width, r.top + b.top * r.height, r.left + b.right * r.width, r.top + b.bottom * r.height);
    final rx = px.width * 0.46, ry = math.max(6.0, px.width * 0.07);
    final ctr = Offset(px.center.dx, px.bottom - ry * 0.35);
    c.save();
    c.translate(ctr.dx, ctr.dy);
    c.scale(1, ry / rx);
    c.drawCircle(Offset.zero, rx, Paint()..shader = ui.Gradient.radial(Offset.zero, rx, [const Color(0x47000000), const Color(0x00000000)]));
    c.restore();
  }
  paintCut(c, it, r, live: live);
}

/// The product alone: the mask with the touch-ups, then the photo kept only inside it.
void paintCut(Canvas c, Item it, Rect r, {Stroke? live}) {
  final o = it.original!, m = it.mask!;
  final hi = Paint()..filterQuality = FilterQuality.high;
  c.saveLayer(r.inflate(2), Paint());
  c.drawImageRect(m, Rect.fromLTWH(0, 0, m.width.toDouble(), m.height.toDouble()), r, hi);
  for (final st in [...it.strokes, ?live]) {
    final p = Paint()
      ..color = Colors.black
      ..blendMode = st.brush == Brush.erase ? BlendMode.clear : BlendMode.srcOver
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = st.radius * 2 * r.width;
    final pts = [for (final q in st.points) Offset(r.left + q.dx * r.width, r.top + q.dy * r.height)];
    if (pts.length == 1) {
      c.drawCircle(pts.first, st.radius * r.width, p..style = PaintingStyle.fill);
    } else if (pts.length > 1) {
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final q in pts.skip(1)) {
        path.lineTo(q.dx, q.dy);
      }
      c.drawPath(path, p);
    }
  }
  c.drawImageRect(o, Rect.fromLTWH(0, 0, o.width.toDouble(), o.height.toDouble()), r, hi..blendMode = BlendMode.srcIn);
  c.restore();
}

/// The finished picture as PNG or JPG bytes. Long side: the photo's own size for Original, else 2000 px.
Future<Uint8List> renderPicture(Item it, Look l) async {
  final o = it.original!;
  final long = l.ratio.value == null ? math.max(o.width, o.height).toDouble() : 2000.0;
  final s = sceneSize(it, l, long);
  final rec = ui.PictureRecorder();
  paintScene(Canvas(rec), s, it, l);
  final pic = rec.endRecording();
  final im = await pic.toImage(s.width.round(), s.height.round());
  try {
    if (l.jpg) {
      final raw = (await im.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      return await encodeJpg(raw.buffer.asUint8List(), im.width, im.height);
    }
    return (await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  } finally {
    im.dispose();
    pic.dispose();
  }
}
