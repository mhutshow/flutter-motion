// Records a screen to PNG frames from a widget test, to make a demo GIF or
// video without a phone or a simulator. Every frame is exact, so the clip
// is smooth however slow the machine is.
//
// Copy into `test/`, then write a test like:
//
//   void main() {
//     clip(
//       'checkout',
//       const CheckoutScreen(),
//       out: 'build/clips',
//       theme: appTheme,
//       fonts: {
//         'Inter': ['assets/fonts/Inter-Regular.ttf', 'assets/fonts/Inter-Bold.ttf'],
//         'MaterialIcons': ['<flutter>/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'],
//       },
//       (r) async {
//         await r.run(1500);                          // the screen arrives
//         await r.tap(find.text('Pay'), after: 1800);
//         await r.drag(const Offset(195, 500), const Offset(0, -300));
//       },
//     );
//   }
//
// Run it with `flutter test test/my_clips_test.dart`, then join the frames:
//
//   ffmpeg -framerate 25 -i build/clips/checkout/f%04d.png -vf \
//     "fps=20,scale=360:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4" \
//     checkout.gif
//
// Without real fonts every letter is drawn as a box, so always pass the
// app's fonts (and MaterialIcons / CupertinoIcons if the screen uses them).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _frame = Duration(milliseconds: 40); // 25 frames a second

final _boundary = GlobalKey();
final _touch = ValueNotifier<Offset?>(null);

class Rec {
  Rec._(this.tester, this._dir, this._scale) {
    final d = Directory(_dir);
    if (d.existsSync()) d.deleteSync(recursive: true);
    d.createSync(recursive: true);
  }

  final WidgetTester tester;
  final String _dir;
  final double _scale;
  int _n = 0;

  Future<void> _shot() => tester.runAsync(() async {
    final ro =
        _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ui.Image image = await ro.toImage(pixelRatio: _scale);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File(
      '$_dir/f${(_n++).toString().padLeft(4, '0')}.png',
    ).writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });

  /// Let [ms] pass, recording.
  Future<void> run(int ms) async {
    for (var t = 0; t < ms; t += _frame.inMilliseconds) {
      await tester.pump(_frame);
      await _shot();
    }
  }

  /// Let [ms] pass without recording (skip a dull wait).
  Future<void> skip(int ms) async {
    for (var t = 0; t < ms; t += _frame.inMilliseconds) {
      await tester.pump(_frame);
    }
  }

  /// A tap, shown as a dot, then [after] ms to watch what it caused.
  Future<void> tap(Finder target, {int hold = 120, int after = 900}) =>
      tapAt(tester.getCenter(target.first), hold: hold, after: after);

  Future<void> tapAt(Offset at, {int hold = 120, int after = 900}) async {
    _touch.value = at;
    final gesture = await tester.startGesture(at);
    await run(hold);
    await gesture.up();
    _touch.value = null;
    await run(after);
  }

  /// A finger drag from [from] by [by] over [ms], eased like a real one.
  /// [holdEnd] keeps the finger down at the end before letting go.
  Future<void> drag(
    Offset from,
    Offset by, {
    int ms = 500,
    int holdEnd = 0,
    int after = 900,
  }) async {
    _touch.value = from;
    final gesture = await tester.startGesture(from);
    await run(80);
    final steps = (ms / _frame.inMilliseconds).round();
    var last = Offset.zero;
    for (var i = 1; i <= steps; i++) {
      final at = by * Curves.easeInOut.transform(i / steps);
      await gesture.moveBy(at - last);
      last = at;
      _touch.value = from + at;
      await tester.pump(_frame);
      await _shot();
    }
    if (holdEnd > 0) await run(holdEnd);
    await gesture.up();
    _touch.value = null;
    await run(after);
  }
}

/// One clip: shows [home], runs [script], writes frames to `out/name`.
void clip(
  String name,
  Widget home,
  Future<void> Function(Rec r) script, {
  required String out,
  ThemeData? theme,
  Map<String, List<String>> fonts = const {},
  Size size = const Size(390, 800),
  EdgeInsets safeArea = const EdgeInsets.only(top: 14, bottom: 10),
  double scale = 1.5,
}) {
  testWidgets(name, (tester) async {
    for (final family in fonts.entries) {
      final loader = FontLoader(family.key);
      for (final path in family.value) {
        final bytes = File(path).readAsBytesSync();
        loader.addFont(Future.value(ByteData.view(bytes.buffer)));
      }
      await loader.load();
    }
    // Tests paint shadows as solid blocks unless told otherwise.
    debugDisableShadows = false;
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    _touch.value = null;
    await tester.pumpWidget(
      RepaintBoundary(
        key: _boundary,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              MediaQuery(
                data: MediaQueryData(size: size, padding: safeArea),
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: theme,
                  home: home,
                ),
              ),
              ValueListenableBuilder<Offset?>(
                valueListenable: _touch,
                builder: (_, at, _) => at == null
                    ? const SizedBox()
                    : Positioned(
                        left: at.dx - 19,
                        top: at.dy - 19,
                        child: IgnorePointer(
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0x4D3B82F6),
                              border: Border.all(
                                color: const Color(0xCC3B82F6),
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
    try {
      await script(Rec._(tester, '$out/$name', scale));
    } finally {
      // The test binding checks this was put back.
      debugDisableShadows = true;
    }
  });
}
