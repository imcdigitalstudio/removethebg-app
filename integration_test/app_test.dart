import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:removethebg/main.dart' as app;

/// Runs on a real iPhone simulator:
/// flutter drive --driver=test_driver/integration_test.dart --target=integration_test/app_test.dart --dart-define=DEMO=true
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> wait(WidgetTester t, [int ms = 1200]) async {
    final end = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(end)) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> snap(String name) async {
    try {
      await binding.convertFlutterSurfaceToImage();
    } catch (_) {}
    try {
      await binding.takeScreenshot(name);
    } catch (e) {
      debugPrint('SHOT FAILED $name: $e');
    }
  }

  /// Waits up to [sec] seconds for a widget to show (photos decode slowly in a debug build).
  Future<void> until(WidgetTester t, Finder f, [int sec = 40]) async {
    final end = DateTime.now().add(Duration(seconds: sec));
    while (f.evaluate().isEmpty && DateTime.now().isBefore(end)) {
      await t.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> tap(WidgetTester t, String key, [int ms = 1200]) async {
    final f = find.byKey(Key(key));
    await t.ensureVisible(f);
    await wait(t, 900); // let the scroll settle before tapping
    await t.tap(f);
    await wait(t, ms);
  }

  testWidgets('every screen on the phone', (t) async {
    app.main();
    await wait(t, 8000);
    expect(find.text('Choose photos'), findsOneWidget);
    await snap('1-home');

    await tap(t, 'sample-headphones', 1000);
    await until(t, find.byKey(const Key('stage')));
    await wait(t, 1500);
    if (find.byKey(const Key('stage')).evaluate().isEmpty) {
      await snap('2-editor-problem');
      for (final e in find.byType(Text).evaluate()) {
        debugPrint('ON SCREEN: ${(e.widget as Text).data}');
      }
    }
    expect(find.byKey(const Key('stage')), findsOneWidget);
    await snap('2-editor');
    await tap(t, 'bg-white');
    await tap(t, 'tab-1');
    await tap(t, 'ratio-square');
    await snap('3-square');
    await tap(t, 'tab-3');
    await tap(t, 'preset-Instagram', 2000);
    await snap('4-instagram');
    await tap(t, 'tab-2');
    await tap(t, 'erase');
    final stage = t.getCenter(find.byKey(const Key('stage')));
    await t.dragFrom(stage + const Offset(-60, -60), const Offset(40, 0));
    await wait(t);
    await tap(t, 'undo');
    await snap('5-touchup');

    await t.pageBack();
    await wait(t);
    await tap(t, 'credits', 2000);
    expect(find.text('Credit packs'), findsOneWidget);
    await snap('6-credits');
    await t.pageBack();
    await wait(t);
    await tap(t, 'settings');
    await snap('7-about');
    debugPrint('SCREENS DONE');
  });
}
