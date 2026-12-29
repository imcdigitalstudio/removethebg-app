import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'credits_screen.dart';
import 'editor_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static Future<void> pick(BuildContext context, {bool camera = false}) async {
    final app = Scope.read(context);
    final c = app.credits;
    if (!c.demo && c.left == 0) {
      final go = await startFreeOrBuy(context);
      if (!go || !context.mounted) return;
    }
    final picker = ImagePicker();
    final List<XFile> files;
    try {
      if (camera) {
        final f = await picker.pickImage(source: ImageSource.camera, maxWidth: 3000, maxHeight: 3000, imageQuality: 92);
        files = f == null ? [] : [f];
      } else {
        files = await picker.pickMultiImage(maxWidth: 3000, maxHeight: 3000, imageQuality: 92, limit: 20);
      }
    } catch (_) {
      if (context.mounted) toast(context, camera ? 'Please allow the camera in Settings to take a photo.' : 'Please allow photo access in Settings to choose photos.');
      return;
    }
    if (files.isEmpty || !context.mounted) return;
    final photos = [for (final f in files) (f.name.replaceAll(RegExp(r'\.[^.]+$'), ''), await f.readAsBytes())];
    if (!context.mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EditorScreen()));
    await app.addPhotos(photos);
  }

  /// No credits: offer the 3 free photos if this iPhone still has them, else the credit packs.
  /// Returns true when there are credits to use now.
  static Future<bool> startFreeOrBuy(BuildContext context) async {
    final c = Scope.read(context).credits;
    if (c.freeAvailable == null) await c.checkFree();
    if (!context.mounted) return false;
    if (c.freeAvailable == true) {
      final ok = await showModalBottomSheet<bool>(context: context, showDragHandle: true, builder: (_) => const FreeSheet());
      return ok == true && c.left > 0;
    }
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CreditsScreen(reason: 'Removing a background uses 1 credit per photo.')));
    return c.left > 0;
  }

  @override
  Widget build(BuildContext context) {
    final app = Scope.of(context);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Row(children: [Logo(size: 32), SizedBox(width: 10), Text('RemoveTheBG')]),
        actions: [
          CreditPill(onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CreditsScreen()))),
          IconButton(key: const Key('settings'), icon: const Icon(Icons.more_horiz_rounded), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()))),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const Text('MADE FOR ONLINE SELLERS', style: TextStyle(fontSize: 12.5, letterSpacing: 1.2, fontWeight: FontWeight.w800, color: Pal.green)),
          const SizedBox(height: 8),
          const Text('Remove the background from any product photo', style: TextStyle(fontSize: 31, height: 1.08, fontWeight: FontWeight.w800, color: Pal.ink, letterSpacing: -0.6)),
          const SizedBox(height: 10),
          Text(app.credits.left > 0 ? 'Clean, sharp cutouts for Amazon, Etsy, Shopify and more.' : 'Clean, sharp cutouts for Amazon, Etsy, Shopify and more. Your first 3 photos are free.',
              style: const TextStyle(fontSize: 16.5, height: 1.35, color: Pal.muted, fontWeight: FontWeight.w500)),
          const SizedBox(height: 18),
          const BeforeAfter(),
          const SizedBox(height: 18),
          FilledButton.icon(key: const Key('choose'), onPressed: () => pick(context), icon: const Icon(Icons.photo_library_rounded), label: const Text('Choose photos')),
          const SizedBox(height: 10),
          OutlinedButton.icon(key: const Key('camera'), onPressed: () => pick(context, camera: true), icon: const Icon(Icons.photo_camera_rounded), label: const Text('Take a photo')),
          const SizedBox(height: 26),
          const Text('Try a free sample', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Pal.ink)),
          const SizedBox(height: 10),
          Row(children: [
            for (final s in samples) ...[
              Expanded(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Material(
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Pal.line)),
                    child: InkWell(
                      key: Key('sample-$s'),
                      onTap: () {
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EditorScreen()));
                        app.openSample(s);
                      },
                      child: Image.asset('assets/demo/$s.jpg', fit: BoxFit.cover),
                    ),
                  ),
                ),
              ),
              if (s != samples.last) const SizedBox(width: 10),
            ],
          ]),
          const SizedBox(height: 26),
          const _Promise(Icons.card_giftcard_rounded, '3 free photos', 'Full size, no watermark. No email or sign-up.'),
          const _Promise(Icons.all_inclusive_rounded, 'Credits never expire', 'Credits you buy in the app stay until you use them.'),
          const _Promise(Icons.block_rounded, 'No subscription', 'Pay once for a pack. 1 credit is 1 photo.'),
          const _Promise(Icons.storefront_rounded, 'Ready for marketplaces', 'One tap for Amazon, eBay, Etsy, Shopify and Instagram sizes.'),
        ],
      ),
    );
  }
}

class _Promise extends StatelessWidget {
  const _Promise(this.icon, this.title, this.text);
  final IconData icon;
  final String title, text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Card2(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(color: Pal.tint, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: Pal.green, size: 22)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: Pal.ink)),
                const SizedBox(height: 3),
                Text(text, style: const TextStyle(fontSize: 14.5, height: 1.3, color: Pal.muted, fontWeight: FontWeight.w500)),
              ]),
            ),
          ]),
        ),
      );
}

/// Drag the line to compare the photo with its cutout, like the website's hero.
class BeforeAfter extends StatefulWidget {
  const BeforeAfter({super.key});
  @override
  State<BeforeAfter> createState() => _BeforeAfterState();
}

class _BeforeAfterState extends State<BeforeAfter> {
  double p = 0.5;
  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        return GestureDetector(
          onHorizontalDragUpdate: (d) => setState(() => p = (d.localPosition.dx / w).clamp(0.04, 0.96)),
          onTapDown: (d) => setState(() => p = (d.localPosition.dx / w).clamp(0.04, 0.96)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(fit: StackFit.expand, children: [
              const CustomPaint(painter: Checker(cell: 16)),
              Image.asset('assets/demo/hero-after.png', fit: BoxFit.cover),
              ClipRect(clipper: _Left(p), child: Image.asset('assets/demo/headphones.jpg', fit: BoxFit.cover)),
              Positioned(left: p * w - 1.5, top: 0, bottom: 0, child: Container(width: 3, color: Colors.white)),
              Positioned(
                left: p * w - 20,
                top: box.maxHeight / 2 - 20,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .2), blurRadius: 10)]),
                  child: const Icon(Icons.unfold_more_rounded, color: Pal.ink, size: 24),
                ),
              ),
              const Positioned(left: 12, top: 12, child: _Tag('Before')),
              const Positioned(right: 12, top: 12, child: _Tag('After')),
            ]),
          ),
        );
      }),
    );
  }
}

class _Left extends CustomClipper<Rect> {
  _Left(this.p);
  final double p;
  @override
  Rect getClip(Size s) => Rect.fromLTWH(0, 0, s.width * p, s.height);
  @override
  bool shouldReclip(_Left o) => o.p != p;
}

class _Tag extends StatelessWidget {
  const _Tag(this.t);
  final String t;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .72), borderRadius: BorderRadius.circular(99)),
        child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
      );
}

/// "Your first 3 photos are free" sheet.
class FreeSheet extends StatefulWidget {
  const FreeSheet({super.key});
  @override
  State<FreeSheet> createState() => _FreeSheetState();
}

class _FreeSheetState extends State<FreeSheet> {
  bool busy = false;
  String error = '';
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Icon(Icons.card_giftcard_rounded, size: 44, color: Pal.green),
          const SizedBox(height: 10),
          const Text('Your first 3 photos are free', textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Pal.ink)),
          const SizedBox(height: 8),
          const Text('Full size and no watermark. No email or sign-up needed. One free set per iPhone.', textAlign: TextAlign.center, style: TextStyle(fontSize: 15.5, height: 1.35, color: Pal.muted, fontWeight: FontWeight.w500)),
          if (error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error, textAlign: TextAlign.center, style: const TextStyle(color: Pal.red, fontWeight: FontWeight.w600))),
          const SizedBox(height: 18),
          FilledButton(
            key: const Key('start-free'),
            onPressed: busy
                ? null
                : () async {
                    setState(() {
                      busy = true;
                      error = '';
                    });
                    try {
                      await Scope.read(context).credits.startFree();
                      if (context.mounted) Navigator.of(context).pop(true);
                    } catch (e) {
                      setState(() {
                        busy = false;
                        error = e.toString();
                      });
                    }
                  },
            child: Text(busy ? 'Starting…' : 'Start my 3 free photos'),
          ),
        ]),
      ),
    );
  }
}
