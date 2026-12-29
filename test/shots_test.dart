@Tags(['shots'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:removethebg/app_state.dart';
import 'package:removethebg/credits.dart';
import 'package:removethebg/main.dart';
import 'package:removethebg/scene.dart';
import 'package:removethebg/screens/credits_screen.dart';
import 'package:removethebg/screens/editor_screen.dart';
import 'package:removethebg/screens/home_screen.dart';
import 'package:removethebg/screens/settings_screen.dart';

import 'helpers.dart';

/// Saves screen pictures to build/shots: flutter test --tags shots test/shots_test.dart
void main() {
  testWidgets('pictures', (t) async {
    await t.runAsync(loadFonts);
    t.view.physicalSize = const Size(1206, 2622); // iPhone 16 Pro
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final app = AppState(credits: Credits(api: FakeServer().api(), device: FakeDevice(), demo: true));
    await t.runAsync(app.start);

    Future<void> show(Widget home, String name, {Future<void> Function()? then}) async {
      await t.pumpWidget(RepaintBoundary(key: shotKey, child: RemoveTheBGApp(key: UniqueKey(), app: app, home: home)));
      await t.pump(const Duration(milliseconds: 400));
      if (then != null) await then();
      await t.pump(const Duration(milliseconds: 400));
      await shot(t, name);
    }

    await show(const HomeScreen(), '1-home');
    await t.runAsync(() => app.openSample('headphones'));
    app.look
      ..bg = Bg.clear
      ..ratio = Ratio.original;
    await show(const EditorScreen(), '2-editor-clear');
    app.applyPreset(presets.first); // Amazon
    await show(const EditorScreen(tab: 3), '3-editor-amazon');
    await t.runAsync(() => app.openSample('watch'));
    app.look
      ..bg = Bg.gradient
      ..gradient = 0
      ..ratio = Ratio.portrait
      ..fill = 72
      ..shadow = true;
    await show(const EditorScreen(tab: 0), '4-editor-gradient');
    await t.runAsync(() => app.openSample('handbag'));
    app.look
      ..bg = Bg.color
      ..color = swatches[3]
      ..ratio = Ratio.square
      ..fill = 80;
    await show(const EditorScreen(tab: 1), '5-editor-size');
    await show(const EditorScreen(tab: 2), '6-editor-touchup');
    await show(const CreditsScreen(), '7-credits');
    await show(const Scaffold(body: SizedBox.expand()), '8-free', then: () async {
      showModalBottomSheet(context: t.element(find.byType(Scaffold)), showDragHandle: true, builder: (_) => const FreeSheet());
      await t.pump(const Duration(milliseconds: 600));
    });
    await show(const SettingsScreen(), '9-about');
  });
}
