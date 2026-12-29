import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:removethebg/api.dart';
import 'package:removethebg/device.dart';

/// Real fonts, so text has its true width in tests and pictures.
Future<void> loadFonts() async {
  final loader = FontLoader('InterTight');
  for (final w in [500, 600, 700, 800]) {
    loader.addFont(rootBundle.load('assets/fonts/InterTight-$w.ttf'));
  }
  await loader.load();
  final icons = FontLoader('MaterialIcons');
  icons.addFont(File('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytes().then((b) => ByteData.view(b.buffer)));
  await icons.load();
}

final shotKey = GlobalKey();

Future<void> loadImages(WidgetTester t) async {
  for (var round = 0; round < 2; round++) {
    final elements = find.byType(Image).evaluate().toList();
    await t.runAsync(() async {
      for (final e in elements) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> shot(WidgetTester t, String name) async {
  await loadImages(t);
  await t.pump(const Duration(milliseconds: 100));
  final b = t.renderObject(find.byKey(shotKey)) as RenderRepaintBoundary;
  final img = await t.runAsync(() async {
    final i = await b.toImage(pixelRatio: t.view.devicePixelRatio);
    return (await i.toByteData(format: ui.ImageByteFormat.png))!;
  });
  Directory('build/shots').createSync(recursive: true);
  File('build/shots/$name.png').writeAsBytesSync(img!.buffer.asUint8List());
}

/// Keychain stand-in.
class FakeDevice extends Device {
  final Map<String, String> data = {};
  @override
  Future<String> id() async => data['rtbg.device'] ??= 'a' * 32;
  @override
  Future<String> deviceCheckToken() async => '';
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> write(String key, String value) async => data[key] = value;
}

/// A pretend removethebg.com server, holding codes and their credits like the real one.
class FakeServer {
  final Map<String, int> left = {};
  final Map<String, int> total = {};
  final List<String> calls = [];
  bool freeUsed = false;
  String nextCode = 'RTBG-2345-6789';
  late List<int> maskPng;

  Map<String, dynamic> _info(String c) => {'code': c, 'total': total[c], 'left': left[c], 'expires': DateTime(2126).millisecondsSinceEpoch, 'expired': false, 'pack': 'apple'};

  Api api() => Api(base: 'https://test/api', client: MockClient((r) async {
        final path = r.url.path.split('/').last;
        calls.add(path);
        final b = jsonDecode(r.body) as Map<String, dynamic>;
        http.Response j(Object o, [int s = 200]) => http.Response(jsonEncode(o), s, headers: {'content-type': 'application/json'});
        switch (path) {
          case 'balance':
            final list = [for (final c in (b['codes'] as List)) if (left.containsKey(c)) _info(c as String)];
            return j({'codes': list, 'left': list.fold<int>(0, (a, x) => a + (x['left'] as int))});
          case 'free-ios':
            if (b['check'] == true) return j({'ok': true, 'available': !freeUsed});
            if (freeUsed) return j({'ok': false, 'error': 'This iPhone has already used its 3 free photos.', 'code': 'already_used'}, 429);
            freeUsed = true;
            left[nextCode] = 3;
            total[nextCode] = 3;
            return j({'ok': true, ..._info(nextCode)});
          case 'apple-claim':
            if (b['jws'] != 'good.jws.sig') return j({'ok': false, 'error': 'This purchase could not be checked with Apple.'}, 400);
            left['RTBG-APPL-EEEE'] = 50;
            total['RTBG-APPL-EEEE'] = 50;
            return j({'ok': true, ..._info('RTBG-APPL-EEEE')});
          case 'cutout':
            final c = b['code'] as String;
            if ((left[c] ?? 0) < 1) return j({'ok': false, 'error': 'No credits left on this code.', 'code': 'no_credits'}, 402);
            left[c] = left[c]! - 1;
            return http.Response.bytes(maskPng, 200, headers: {'content-type': 'image/png', 'x-credits-left': '${left[c]}'});
        }
        return j({'error': 'not found'}, 404);
      }));
}
