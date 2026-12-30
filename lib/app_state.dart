import 'package:flutter/services.dart';

import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'credits.dart';
import 'photo.dart';
import 'purchases.dart';
import 'scene.dart';

/// An asset's bytes. (ByteData from the asset bundle can be a window into a bigger buffer.)
Future<Uint8List> assetBytes(String path) async {
  final b = await rootBundle.load(path);
  return b.buffer.asUint8List(b.offsetInBytes, b.lengthInBytes);
}

/// Ready-made samples: free, nothing is sent, so people can see the result first.
const samples = ['headphones', 'watch', 'handbag', 'mug'];

class AppState extends ChangeNotifier {
  AppState({Credits? credits}) : credits = credits ?? Credits() {
    purchases = Purchases(this.credits);
    this.credits.addListener(notifyListeners);
    purchases.onChange = notifyListeners;
  }
  final Credits credits;
  late final Purchases purchases;
  final Look look = Look();
  final List<Item> items = [];
  int current = 0;
  String status = '';

  Item? get item => items.isEmpty ? null : items[current.clamp(0, items.length - 1)];

  Future<void> start() async {
    await Future.wait([credits.load(), purchases.init()]);
  }

  void changed() => notifyListeners();

  void select(int i) {
    current = i;
    notifyListeners();
  }

  void say(String s) {
    status = s;
    notifyListeners();
  }

  Future<void> openSample(String name) async {
    final photo = await assetBytes('assets/demo/$name.jpg');
    final cut = await assetBytes('assets/demo/$name-cut.png');
    final it = Item(name, photo)..sample = true;
    items
      ..clear()
      ..add(it);
    current = 0;
    it.busy = true;
    notifyListeners();
    try {
      it.original = await decodeImage(photo);
      await _setMask(it, cut);
      status = 'This is a free sample. Add your own photo to try yours.';
    } catch (e) {
      it.error = e.toString();
    }
    it.busy = false;
    notifyListeners();
  }

  /// Removes the background of each photo, one after the other (1 credit each).
  Future<void> addPhotos(List<(String, Uint8List)> photos) async {
    if (photos.isEmpty) return;
    final room = credits.demo ? photos.length : credits.left;
    final take = photos.take(room).toList();
    items
      ..clear()
      ..addAll([for (final (n, b) in take) Item(n, b)]);
    current = 0;
    status = photos.length > take.length ? 'You have $room credit${room == 1 ? '' : 's'}, so the first $room photo${room == 1 ? '' : 's'} will be done.' : '';
    notifyListeners();
    for (final (i, it) in items.indexed) {
      it.busy = true;
      if (items.length > 1) status = 'Removing background ${i + 1} of ${items.length}…';
      notifyListeners();
      try {
        it.original = await decodeImage(it.bytes, maxSide: 3000);
        if (credits.demo) {
          final name = samples[i % samples.length];
          it.original = await decodeImage(await assetBytes('assets/demo/$name.jpg'));
          await _setMask(it, await assetBytes('assets/demo/$name-cut.png'));
        } else {
          final data = await uploadData(it.bytes);
          await _setMask(it, await credits.cutout(data));
        }
        if (it.box.isEmpty) it.error = 'No clear product found in this photo. Please try one where the product is easy to see.';
      } on ApiError catch (e) {
        it.error = e.message;
      } catch (e) {
        it.error = e is FormatException ? e.message : 'Could not read this photo. Please try another one.';
      }
      it.busy = false;
      notifyListeners();
    }
    final ok = items.where((i) => i.ready).length;
    status = ok == 0 ? '' : (items.length > 1 ? '$ok photo${ok == 1 ? '' : 's'} ready' : 'Background removed');
    notifyListeners();
  }

  Future<void> _setMask(Item it, Uint8List png) async {
    final m = await cleanMask(png);
    it.mask = await imageFromRgba(m.rgba, m.width, m.height);
    it.box = m.box;
  }

  void applyPreset(Preset p) {
    p.apply(look);
    notifyListeners();
  }
}
