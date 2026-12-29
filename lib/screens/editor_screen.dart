import 'dart:io';

import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../app_state.dart';
import '../photo.dart';
import '../scene.dart';
import '../theme.dart';
import '../widgets.dart';
import 'home_screen.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, this.tab = 0});
  final int tab;
  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late int tab = widget.tab;
  Brush? brush;
  double brushSize = 0.04; // share of the photo's width
  Stroke? live;
  bool saving = false;

  @override
  Widget build(BuildContext context) {
    final app = Scope.of(context);
    final it = app.item;
    return Scaffold(
      appBar: AppBar(
        title: Text(it?.sample == true ? 'Free sample' : 'Edit'),
        actions: [
          IconButton(key: const Key('share'), tooltip: 'Share', onPressed: it?.ready == true && !saving ? () => _share(app) : null, icon: const Icon(Icons.ios_share_rounded)),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(children: [
        Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8), child: _stage(app, it))),
        if (app.items.length > 1) _strip(app),
        if (app.status.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 6),
            child: Text(app.status, key: const Key('status'), textAlign: TextAlign.center, style: const TextStyle(color: Pal.muted, fontWeight: FontWeight.w600, fontSize: 14)),
          ),
        _tabs(),
        SizedBox(height: 132, child: _panel(app, it)),
        SafeArea(top: false, child: _bottom(app, it)),
      ]),
    );
  }

  Widget _stage(AppState app, Item? it) {
    if (it == null) return const SizedBox();
    if (it.error != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline_rounded, size: 40, color: Pal.red),
          const SizedBox(height: 10),
          Text(it.error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: Pal.body, fontWeight: FontWeight.w600)),
        ]),
      );
    }
    if (!it.ready) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ClipRRect(borderRadius: BorderRadius.circular(16), child: ConstrainedBox(constraints: const BoxConstraints(maxHeight: 280), child: Opacity(opacity: .55, child: Image.memory(it.bytes, fit: BoxFit.contain)))),
          const SizedBox(height: 18),
          const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3, color: Pal.ink)),
          const SizedBox(height: 10),
          const Text('Removing background…', style: TextStyle(fontWeight: FontWeight.w700, color: Pal.ink, fontSize: 16)),
        ]),
      );
    }
    final l = app.look;
    return LayoutBuilder(builder: (context, box) {
      final o = it.original!;
      final ar = l.ratio.value ?? o.width / o.height;
      var w = box.maxWidth, h = w / ar;
      if (h > box.maxHeight) {
        h = box.maxHeight;
        w = h * ar;
      }
      final size = Size(w, h);
      Offset toPhoto(Offset p) {
        final r = photoRect(it, l, size);
        return Offset((p.dx - r.left) / r.width, (p.dy - r.top) / r.height);
      }

      return Center(
        child: Container(
          key: const Key('stage'),
          width: w,
          height: h,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: Pal.line), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 24, offset: const Offset(0, 10))]),
          clipBehavior: Clip.antiAlias,
          child: GestureDetector(
            onPanStart: brush == null
                ? null
                : (d) => setState(() {
                      live = Stroke(brush!, brushSize * (photoRect(it, l, size).width > 0 ? size.width / photoRect(it, l, size).width : 1))..points.add(toPhoto(d.localPosition));
                    }),
            onPanUpdate: brush == null ? null : (d) => setState(() => live?.points.add(toPhoto(d.localPosition))),
            onPanEnd: brush == null
                ? null
                : (_) => setState(() {
                      if (live != null) it.strokes.add(live!);
                      live = null;
                    }),
            child: CustomPaint(size: size, painter: _ScenePainter(it, l, live, it.strokes.length)),
          ),
        ),
      );
    });
  }

  Widget _strip(AppState app) => SizedBox(
        height: 64,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          itemCount: app.items.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final it = app.items[i];
            return GestureDetector(
              onTap: () => app.select(i),
              child: Container(
                width: 52,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: i == app.current ? Pal.ink : Pal.line, width: i == app.current ? 2.4 : 1)),
                clipBehavior: Clip.antiAlias,
                child: Stack(fit: StackFit.expand, children: [
                  Image.memory(it.bytes, fit: BoxFit.cover, cacheWidth: 160),
                  if (it.busy) Container(color: Colors.white70, child: const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: Pal.ink)))),
                  if (it.error != null) Container(color: Colors.white70, child: const Icon(Icons.error_outline_rounded, color: Pal.red)),
                ]),
              ),
            );
          },
        ),
      );

  Widget _tabs() {
    const names = ['Background', 'Size', 'Touch up', 'Presets'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: Pal.bg2, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          for (final (i, n) in names.indexed)
            Expanded(
              child: GestureDetector(
                key: Key('tab-$i'),
                onTap: () => setState(() {
                  tab = i;
                  if (i != 2) brush = null;
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(color: tab == i ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(10), boxShadow: tab == i ? [BoxShadow(color: Colors.black.withValues(alpha: .08), blurRadius: 6)] : null),
                  child: Text(n, textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: tab == i ? Pal.ink : Pal.muted)),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _row(List<Widget> children) => ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
        for (final c in children) Padding(padding: const EdgeInsets.only(right: 8), child: Center(child: c)),
      ]);

  Widget _panel(AppState app, Item? it) {
    final l = app.look;
    void set(void Function() f) {
      f();
      app.changed();
    }

    switch (tab) {
      case 0:
        return Column(children: [
          SizedBox(
            height: 62,
            child: _row([
              _Swatch(key: const Key('bg-clear'), on: l.bg == Bg.clear, label: 'Clear', child: const CustomPaint(painter: Checker(cell: 7)), onTap: () => set(() => l.bg = Bg.clear)),
              _Swatch(key: const Key('bg-white'), on: l.bg == Bg.white, label: 'White', child: Container(color: Colors.white), onTap: () => set(() => l.bg = Bg.white)),
              for (final c in swatches) _Swatch(on: l.bg == Bg.color && l.color == c, child: Container(color: c), onTap: () => set(() => l..bg = Bg.color..color = c)),
              for (final (i, g) in gradients.indexed)
                _Swatch(
                    key: Key('bg-grad-$i'),
                    on: l.bg == Bg.gradient && l.gradient == i,
                    child: Container(decoration: BoxDecoration(gradient: LinearGradient(colors: g, begin: Alignment.topLeft, end: Alignment.bottomRight))),
                    onTap: () => set(() => l..bg = Bg.gradient..gradient = i)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              const Text('Soft shadow', style: TextStyle(fontWeight: FontWeight.w700, color: Pal.ink, fontSize: 15)),
              const Spacer(),
              if (l.bg == Bg.clear) const Text('Add a background first  ', style: TextStyle(color: Pal.dim, fontSize: 13)),
              Switch(key: const Key('shadow'), value: l.shadow, onChanged: (v) => set(() => l.shadow = v)),
            ]),
          ),
        ]);
      case 1:
        return Column(children: [
          SizedBox(height: 58, child: _row([for (final r in Ratio.values) Chip2(key: Key('ratio-${r.name}'), label: r.label, on: l.ratio == r, onTap: () => set(() => l.ratio = r))])),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              Text('Product size  ${l.fill.round()}%', style: TextStyle(fontWeight: FontWeight.w700, color: l.ratio == Ratio.original ? Pal.dim : Pal.ink, fontSize: 15)),
              Expanded(child: Slider(value: l.fill, min: 40, max: 100, onChanged: l.ratio == Ratio.original ? null : (v) => set(() => l.fill = v))),
            ]),
          ),
        ]);
      case 2:
        return Column(children: [
          SizedBox(
            height: 58,
            child: _row([
              Chip2(key: const Key('erase'), label: 'Erase', leading: Icon(Icons.auto_fix_normal_rounded, size: 18, color: brush == Brush.erase ? Colors.white : Pal.ink), on: brush == Brush.erase, onTap: () => setState(() => brush = brush == Brush.erase ? null : Brush.erase)),
              Chip2(key: const Key('restore'), label: 'Restore', leading: Icon(Icons.brush_rounded, size: 18, color: brush == Brush.restore ? Colors.white : Pal.ink), on: brush == Brush.restore, onTap: () => setState(() => brush = brush == Brush.restore ? null : Brush.restore)),
              Chip2(
                  key: const Key('undo'),
                  label: 'Undo',
                  leading: const Icon(Icons.undo_rounded, size: 18, color: Pal.ink),
                  on: false,
                  onTap: () {
                    if (it != null && it.strokes.isNotEmpty) set(() => it.strokes.removeLast());
                  }),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: brush == null
                ? const Padding(padding: EdgeInsets.only(top: 10), child: Text('Pick Erase or Restore, then paint on the photo with your finger.', style: TextStyle(color: Pal.muted, fontWeight: FontWeight.w500, fontSize: 14.5)))
                : Row(children: [
                    const Text('Brush size', style: TextStyle(fontWeight: FontWeight.w700, color: Pal.ink, fontSize: 15)),
                    Expanded(child: Slider(value: brushSize, min: 0.01, max: 0.12, onChanged: (v) => setState(() => brushSize = v))),
                  ]),
          ),
        ]);
      default:
        return _row([
          for (final p in presets)
            GestureDetector(
              key: Key('preset-${p.name}'),
              onTap: () {
                app.applyPreset(p);
                toast(context, '${p.name}: ${p.note}');
              },
              child: Container(
                width: 132,
                height: 96,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: Pal.line2)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: Pal.ink)),
                  const SizedBox(height: 4),
                  Text(p.note, maxLines: 3, style: const TextStyle(fontSize: 12.5, height: 1.25, color: Pal.muted, fontWeight: FontWeight.w500)),
                ]),
              ),
            ),
        ]);
    }
  }

  Widget _bottom(AppState app, Item? it) {
    final l = app.look;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(color: Pal.bg2, borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            for (final jpg in [false, true])
              GestureDetector(
                key: Key(jpg ? 'fmt-jpg' : 'fmt-png'),
                onTap: () {
                  l.jpg = jpg;
                  app.changed();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(color: l.jpg == jpg ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(9)),
                  child: Text(jpg ? 'JPG' : 'PNG', style: TextStyle(fontWeight: FontWeight.w800, color: l.jpg == jpg ? Pal.ink : Pal.muted)),
                ),
              ),
          ]),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: it?.sample == true
              ? FilledButton(key: const Key('try-own'), onPressed: () => HomeScreen.pick(context), child: const Text('Try your own photo'))
              : FilledButton.icon(
                  key: const Key('save'),
                  onPressed: it?.ready == true && !saving ? () => _save(app) : null,
                  icon: const Icon(Icons.download_rounded),
                  label: Text(saving ? 'Saving…' : (app.items.where((i) => i.ready).length > 1 ? 'Save all to Photos' : 'Save to Photos')),
                ),
        ),
      ]),
    );
  }

  Future<void> _save(AppState app) async {
    setState(() => saving = true);
    try {
      if (!await Gal.hasPermission()) await Gal.requestPermission();
      var n = 0;
      for (final it in app.items.where((i) => i.ready)) {
        final bytes = await renderPicture(it, app.look);
        await Gal.putImageBytes(bytes, name: 'removethebg-${it.name}');
        n++;
      }
      if (mounted) toast(context, n > 1 ? '$n pictures saved to Photos' : 'Saved to Photos');
    } on GalException catch (e) {
      if (mounted) toast(context, e.type == GalExceptionType.permissionDenied ? 'Please allow RemoveTheBG to add photos in Settings.' : 'Could not save the picture. Please try again.');
    } catch (_) {
      if (mounted) toast(context, 'Could not save the picture. Please try again.');
    }
    if (mounted) setState(() => saving = false);
  }

  Future<void> _share(AppState app) async {
    final it = app.item!;
    setState(() => saving = true);
    try {
      final bytes = await renderPicture(it, app.look);
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/removethebg-${it.name}.${app.look.jpg ? 'jpg' : 'png'}');
      await f.writeAsBytes(bytes);
      await SharePlus.instance.share(ShareParams(files: [XFile(f.path)]));
    } catch (_) {
      if (mounted) toast(context, 'Could not share the picture. Please try again.');
    }
    if (mounted) setState(() => saving = false);
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.it, this.l, this.live, this.n) : key = (l.bg, l.color, l.gradient, l.ratio, l.fill, l.shadow, l.jpg, live?.points.length);
  final Item it;
  final Look l;
  final Stroke? live;
  final int n;
  final Object key;
  @override
  void paint(Canvas c, Size s) => paintScene(c, s, it, l, checker: true, live: live);
  @override
  bool shouldRepaint(_ScenePainter o) => true;
}

class _Swatch extends StatelessWidget {
  const _Swatch({super.key, required this.on, required this.child, required this.onTap, this.label});
  final bool on;
  final Widget child;
  final VoidCallback onTap;
  final String? label;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: on ? Pal.ink : Pal.line2, width: on ? 3 : 1.2)),
          padding: EdgeInsets.all(on ? 3 : 2),
          child: ClipOval(child: Stack(fit: StackFit.expand, children: [child, if (label != null) Center(child: Text(label!, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Pal.ink)))])),
        ),
      );
}
