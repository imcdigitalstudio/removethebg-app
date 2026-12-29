import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:removethebg/app_state.dart';
import 'package:removethebg/credits.dart';
import 'package:removethebg/photo.dart';
import 'package:removethebg/scene.dart';

import 'helpers.dart';

Uint8List maskPng() {
  // 64x64: a solid square in the middle, the rest see-through
  final m = img.Image(width: 64, height: 64, numChannels: 4);
  for (var y = 0; y < 64; y++) {
    for (var x = 0; x < 64; x++) {
      m.setPixelRgba(x, y, 0, 0, 0, (x >= 16 && x < 48 && y >= 20 && y < 52) ? 255 : 0);
    }
  }
  return img.encodePng(m);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('credit codes are read like the website reads them', () {
    expect(Credits.cleanCode('rtbg 7k2m 9xq4'), 'RTBG-7K2M-9XQ4');
    expect(Credits.cleanCode('7K2M9XQ4'), 'RTBG-7K2M-9XQ4');
    expect(Credits.cleanCode('RTBG-0000-1111'), isNull); // 0, 1 are never used
    expect(Credits.cleanCode('hello'), isNull);
  });

  test('free trial, then cutouts use the code that ends first, skipping empty ones', () async {
    final s = FakeServer()..maskPng = maskPng();
    final c = Credits(api: s.api(), device: FakeDevice(), demo: false);
    await c.load();
    expect(c.left, 0);
    expect(c.freeAvailable, true);
    await c.startFree();
    expect(c.left, 3);
    expect(c.freeAvailable, false);
    expect(() => c.startFree(), throwsA(isA<Exception>()));
    // an empty website code is skipped
    s.left['RTBG-WWWW-WWWW'] = 0;
    s.total['RTBG-WWWW-WWWW'] = 5;
    await c.addCode('rtbg wwww wwww');
    final png = await c.cutout('data:image/jpeg;base64,AAAA');
    expect(png, isNotEmpty);
    expect(c.left, 2);
    // codes are kept in the keychain for next time
    final again = Credits(api: s.api(), device: (c.device as FakeDevice), demo: false);
    await again.load();
    expect(again.left, 2);
  });

  test('an Apple purchase becomes 50 credits that never expire', () async {
    final s = FakeServer();
    final c = Credits(api: s.api(), device: FakeDevice(), demo: false);
    await c.load();
    final got = await c.claimApple('good.jws.sig');
    expect(got.left, 50);
    expect(got.neverExpires, true);
    expect(c.left, 50);
    expect(() => c.claimApple('fake'), throwsA(isA<Exception>()));
  });

  test('no credits: the cutout is refused before anything is sent', () async {
    final s = FakeServer();
    final c = Credits(api: s.api(), device: FakeDevice(), demo: false);
    await c.load();
    await expectLater(c.cutout('x'), throwsA(isA<Exception>()));
    expect(s.calls.where((x) => x == 'cutout'), isEmpty);
  });

  testWidgets('a photo goes through the cutout and saves at the chosen size', (t) async {
    final s = FakeServer()..maskPng = maskPng();
    s.left['RTBG-2345-6789'] = 5;
    s.total['RTBG-2345-6789'] = 5;
    final dev = FakeDevice()..data['rtbg.codes'] = '["RTBG-2345-6789"]';
    final app = AppState(credits: Credits(api: s.api(), device: dev, demo: false));
    await t.runAsync(() async {
      await app.credits.load();
      final photo = img.encodeJpg(img.Image(width: 800, height: 600)..clear(img.ColorRgb8(200, 30, 30)));
      await app.addPhotos([('red', Uint8List.fromList(photo))]);
    });
    final it = app.item!;
    expect(it.error, isNull);
    expect(it.ready, true);
    expect(app.credits.left, 4);
    expect(it.box.left, closeTo(16 / 64, 0.02));
    expect(it.box.top, closeTo(20 / 64, 0.02));

    // square, white, product 50%: 2000 x 2000 picture, product in the middle
    app.look
      ..ratio = Ratio.square
      ..bg = Bg.white
      ..fill = 50
      ..jpg = false;
    final png = await t.runAsync(() => renderPicture(it, app.look));
    final out = img.decodePng(png!)!;
    expect(out.width, 2000);
    expect(out.height, 2000);
    final mid = out.getPixel(1000, 1000), corner = out.getPixel(10, 10);
    expect(mid.r.toInt(), greaterThan(150));
    expect(mid.g.toInt(), lessThan(80));
    expect(corner.r.toInt(), 255);
    expect(corner.g.toInt(), 255);

    // clear PNG keeps see-through corners; erase brush removes the middle
    app.look
      ..ratio = Ratio.original
      ..bg = Bg.clear;
    it.strokes.add(Stroke(Brush.erase, 0.05)..points.add(const Offset(0.5, 0.56)));
    final png2 = await t.runAsync(() => renderPicture(it, app.look));
    final out2 = img.decodePng(png2!)!;
    expect(out2.width, 800);
    expect(out2.getPixel(5, 5).a.toInt(), 0);
    expect(out2.getPixel(400, 336).a.toInt(), lessThan(10)); // erased
    expect(out2.getPixel(300, 400).a.toInt(), 255); // still product

    // JPG has no see-through parts
    app.look.jpg = true;
    final jpg = await t.runAsync(() => renderPicture(it, app.look));
    expect(jpg![0], 0xFF);
    expect(jpg[1], 0xD8);
  });

  testWidgets('samples open free, without the server', (t) async {
    final s = FakeServer();
    final app = AppState(credits: Credits(api: s.api(), device: FakeDevice(), demo: false));
    await t.runAsync(() => app.openSample('mug'));
    expect(app.item!.ready, true);
    expect(s.calls, isEmpty);
    expect(app.item!.box.width, greaterThan(0.3));
    final m = app.item!.mask!;
    expect(m, isA<ui.Image>());
    await rootBundle.load('assets/demo/mug.jpg');
  });
}
