import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talim/figure/figure_stage.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

/// Stands in for the phone's web view and notes what the app asks of it.
class _FakePlatform extends WebViewPlatform {
  final scripts = <String>[];
  String? asset;
  int reloads = 0;
  bool broken = false;
  late void Function(JavaScriptMessage) _say;
  late WebResourceErrorCallback _fail;

  void say(Object message) => _say(JavaScriptMessage(message: jsonEncode(message)));
  void fail(WebResourceErrorType type, {bool mainFrame = true}) =>
      _fail(WebResourceError(errorCode: 1, description: 'test', errorType: type, isForMainFrame: mainFrame));

  /// The settings in the last script, which must call [function].
  Map<String, dynamic> sent(String function) {
    final script = scripts.last;
    expect(script, startsWith('$function('));
    return jsonDecode(jsonDecode(script.substring(function.length + 1, script.length - 1)) as String) as Map<String, dynamic>;
  }

  @override
  PlatformWebViewController createPlatformWebViewController(PlatformWebViewControllerCreationParams params) => _FakeController(params, this);
  @override
  PlatformWebViewWidget createPlatformWebViewWidget(PlatformWebViewWidgetCreationParams params) => _FakeWidget(params);
  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(PlatformNavigationDelegateCreationParams params) => _FakeDelegate(params, this);
}

class _FakeController extends PlatformWebViewController {
  _FakeController(super.params, this.log) : super.implementation();
  final _FakePlatform log;

  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}
  @override
  Future<void> setBackgroundColor(Color color) async {}
  @override
  Future<void> setPlatformNavigationDelegate(PlatformNavigationDelegate handler) async {}
  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams params) async {
    expect(params.name, 'Talim');
    log._say = params.onMessageReceived;
  }

  @override
  Future<void> loadFlutterAsset(String key) async {
    if (log.broken) throw PlatformException(code: 'missing');
    log.asset = key;
  }

  @override
  Future<void> reload() async => log.reloads++;
  @override
  Future<void> runJavaScript(String script) async => log.scripts.add(script);
}

class _FakeWidget extends PlatformWebViewWidget {
  _FakeWidget(super.params) : super.implementation();
  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

class _FakeDelegate extends PlatformNavigationDelegate {
  _FakeDelegate(super.params, this.log) : super.implementation();
  final _FakePlatform log;
  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback callback) async => log._fail = callback;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _FakePlatform web;
  setUp(() => WebViewPlatform.instance = web = _FakePlatform());

  Future<void> show(WidgetTester t, FigureStage stage) async {
    await t.pumpWidget(Directionality(textDirection: TextDirection.ltr, child: stage));
    await t.pump();
  }

  testWidgets('waits for the page, then sends every setting', (t) async {
    await show(t, const FigureStage(id: 'bench', label: 'x'));
    expect(web.asset, 'assets/talim-3d/stage.html');
    await show(t, const FigureStage(id: 'tree', label: 'x', female: true, barefoot: true, flip: true, tall: 160, muscles: {'quads'}, angle: Angle.side, speed: .4));
    expect(web.scripts, isEmpty);
    web.say({'loaded': true});
    expect(web.sent('begin'), {'id': 'tree', 'gender': 'female', 'bare': true, 'flip': true, 'tall': 160, 'mus': ['quads'], 'angle': 'side', 'speed': .4});
  });

  testWidgets('sends changes once, and nothing when nothing changed', (t) async {
    await show(t, const FigureStage(id: 'bench', label: 'x'));
    web.say({'loaded': true});
    await show(t, const FigureStage(id: 'bench', label: 'another label'));
    expect(web.scripts, hasLength(1));
    await show(t, const FigureStage(id: 'row', label: 'x'));
    expect(web.scripts, hasLength(2));
    expect(web.sent('stage.update'), containsPair('id', 'row'));
    expect(web.sent('stage.update'), containsPair('gender', 'male'));
  });

  testWidgets('passes on instructions and drags', (t) async {
    final cues = <int>[];
    var drags = 0;
    await show(t, FigureStage(id: 'bench', label: 'x', onCue: cues.add, onDrag: () => drags++));
    web
      ..say({'loaded': true})
      ..say({'cue': 1})
      ..say({'cue': 2});
    expect(cues, [1, 2]);
    await t.drag(find.byType(FigureStage), const Offset(80, 10));
    final kinds = [for (final s in web.scripts.skip(1)) RegExp(r'^stage\.drag\("(\w+)"').firstMatch(s)![1]];
    expect(kinds.first, 'pointerdown');
    expect(kinds.last, 'pointerup');
    expect(kinds, contains('pointermove'));
    expect(drags, greaterThan(0));
  });

  testWidgets('zooms and moves with two fingers, and still turns with one', (t) async {
    final zoom = FigureZoom();
    await show(t, FigureStage(id: 'idle', label: 'x', zoom: zoom));
    web.say({'loaded': true});
    List<double> last() => [for (final m in RegExp(r'-?\d+(\.\d+)?(e-?\d+)?').allMatches(web.scripts.last)) double.parse(m[0]!)];

    final middle = t.getCenter(find.byType(FigureStage));
    final a = await t.startGesture(middle - const Offset(40, 0), pointer: 1), b = await t.startGesture(middle + const Offset(40, 0), pointer: 2);
    for (var i = 0; i < 6; i++) {
      await a.moveBy(const Offset(-20, 0));
      await b.moveBy(const Offset(20, 0));
    }
    final pinches = web.scripts.where((s) => s.startsWith('stage.zoom(')).toList();
    expect(pinches, isNotEmpty);
    var by = 1.0;
    for (final s in pinches) {
      by *= double.parse(RegExp(r'\(([^,]+),').firstMatch(s)![1]!);
    }
    expect(by, greaterThan(1.5), reason: 'fingers apart makes it bigger');
    await a.moveBy(const Offset(0, 30));
    await b.moveBy(const Offset(0, 30));
    expect(last()[4], greaterThan(0), reason: 'both fingers down moves it down');
    await a.up();
    await b.up();
    await t.pumpAndSettle();

    web.scripts.clear();
    await t.drag(find.byType(FigureStage), const Offset(80, 10));
    await t.pumpAndSettle();
    expect(web.scripts.first, startsWith('stage.drag("pointerdown"'));
    expect(web.scripts.last, startsWith('stage.drag("pointerup"'));
    expect(web.scripts.where((s) => s.startsWith('stage.zoom(')), isEmpty);

    zoom.by(1.5);
    expect(web.scripts.last, allOf(startsWith('stage.zoom(1.5,'), endsWith('true)')));
    zoom.reset();
    expect(web.scripts.last, 'stage.fit()');
  });

  testWidgets('double tap zooms in, then back out', (t) async {
    await show(t, FigureStage(id: 'idle', label: 'x', zoom: FigureZoom()));
    web.say({'loaded': true});
    Future<void> twice() async {
      await t.tap(find.byType(FigureStage));
      await t.pump(const Duration(milliseconds: 80));
      await t.tap(find.byType(FigureStage));
      await t.pumpAndSettle();
    }

    await twice();
    expect(web.scripts.last, startsWith('stage.zoom(2.5,'));
    await twice();
    expect(web.scripts.last, 'stage.fit()');
  });

  testWidgets('says so when 3D is missing', (t) async {
    await show(t, const FigureStage(id: 'bench', label: 'x'));
    web.say({'failed': true});
    await t.pump();
    expect(find.textContaining('can’t be shown'), findsOneWidget);
  });

  testWidgets('says so when the page does not open', (t) async {
    web.broken = true;
    await show(t, const FigureStage(id: 'bench', label: 'x'));
    await t.pump();
    expect(find.textContaining('can’t be shown'), findsOneWidget);
  });

  testWidgets('starts again after iOS stops the web view', (t) async {
    await show(t, const FigureStage(id: 'bench', label: 'x'));
    web
      ..say({'loaded': true})
      ..fail(WebResourceErrorType.unknown, mainFrame: false)
      ..fail(WebResourceErrorType.webContentProcessTerminated);
    expect(web.reloads, 1);
    await show(t, const FigureStage(id: 'row', label: 'x'));
    expect(web.scripts, hasLength(1), reason: 'the page is not ready yet');
    web.say({'loaded': true});
    expect(web.sent('begin'), containsPair('id', 'row'));
    await t.pump();
    expect(find.textContaining('can’t be shown'), findsNothing);
  });

  testWidgets('cleans up, and ignores late messages', (t) async {
    final cues = <int>[];
    await show(t, FigureStage(id: 'bench', label: 'x', onCue: cues.add));
    web.say({'loaded': true});
    await t.pumpWidget(const SizedBox());
    expect(web.scripts.last, 'stage.destroy()');
    web.say({'cue': 2});
    expect(cues, isEmpty);
  });

  test('the 3D files are part of the app', () async {
    for (final f in ['stage.html', 'stage.js', 'talim-3d.js', 'body-data.js']) {
      expect((await rootBundle.load('assets/talim-3d/$f')).lengthInBytes, greaterThan(100), reason: f);
    }
  });

  test('both bodies are complete and fit the skeleton', () {
    final source = File('assets/talim-3d/body-data.js').readAsStringSync();
    final data = jsonDecode(source.substring(source.indexOf('{'), source.lastIndexOf('}') + 1)) as Map<String, dynamic>;
    expect(data.keys, unorderedEquals(['m', 'f']));
    for (final MapEntry(key: who, value: body) in data.entries) {
      final points = base64Decode(body['v'] as String), corners = base64Decode(body['i'] as String).buffer.asUint16List();
      final count = body['nv'] as int;
      expect(points, hasLength(count * 32), reason: who);
      expect(corners, hasLength((body['nf'] as int) * 3), reason: who);
      expect(corners.every((i) => i < count), isTrue, reason: who);
      expect(body['d'], startsWith('data:image/png;base64,'), reason: who);
      final muscles = <int>{};
      var badShares = 0, badBones = 0;
      for (var i = 0; i < points.length; i += 32) {
        if (points.sublist(i + 16, i + 20).reduce((a, b) => a + b) != 255) badShares++;
        if (points.sublist(i + 12, i + 16).any((b) => b > 36)) badBones++;
        if (points[i + 25] > 128) muscles.add(points[i + 24]);
      }
      expect((badShares, badBones), (0, 0), reason: who);
      expect(muscles, containsAll([for (var m = 1; m <= 10; m++) m]), reason: '$who can show every muscle group');
      // Neighbouring points must follow nearly the same joints, or the skin tears and folds when the body moves.
      // Fingers are left out: they bend like hinges.
      Map<int, int> joints(int i) => {
        for (var k = 0; k < 4; k++)
          if (points[i * 32 + 16 + k] > 0) points[i * 32 + 12 + k]: points[i * 32 + 16 + k],
      };
      var tears = 0;
      for (var i = 0; i < corners.length; i++) {
        final a = corners[i], b = corners[i % 3 == 2 ? i - 2 : i + 1];
        if (points[a * 32 + 23] != 0 || points[b * 32 + 23] != 0) continue;
        final p = joints(a), q = joints(b);
        if ({...p.keys, ...q.keys}.any((k) => k % 16 >= 13 && k % 16 <= 15 && k > 12)) continue;
        final apart = {...p.keys, ...q.keys}.fold(0, (sum, k) => sum + ((p[k] ?? 0) - (q[k] ?? 0)).abs()) / 510;
        if (apart > .5) tears++;
      }
      expect(tears, 0, reason: '$who has skin that follows its joints smoothly');
    }
  });
}
