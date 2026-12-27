import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:angry_birds/screens/game_screen.dart';

void main() {
  testWidgets('capture game screen', (tester) async {
    tester.view.physicalSize = const Size(1920, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(key: key, child: const GameScreen(levelIndex: 0)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    final err = tester.takeException();
    print('EXC: $err');
    final boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await boundary.toImage(pixelRatio: 1.0);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('/tmp/shots/screen.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    print('SAVED ${bytes.lengthInBytes}');
  });
}
