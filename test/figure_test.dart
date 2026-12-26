import 'dart:convert';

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
}
