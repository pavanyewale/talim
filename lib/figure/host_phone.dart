import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'host.dart';

StageHost createHost({required String Function() settings, required void Function(String) onMessage}) =>
    // Widget tests have no web view.
    WebViewPlatform.instance == null ? _NoHost() : _WebViewHost(settings, onMessage);

class _WebViewHost implements StageHost {
  _WebViewHost(this._settings, this._onMessage) {
    unawaited(_open());
  }

  final String Function() _settings;
  final void Function(String) _onMessage;
  final _page = WebViewController();
  bool _ready = false, _gone = false;

  @override
  late final Widget view = WebViewWidget(controller: _page);

  Future<void> _open() async {
    try {
      await _page.setJavaScriptMode(JavaScriptMode.unrestricted);
      await _page.setBackgroundColor(const Color(0x00000000));
      await _page.setNavigationDelegate(NavigationDelegate(onWebResourceError: (e) {
        if (_gone || e.isForMainFrame == false) return;
        if (e.errorType == WebResourceErrorType.webContentProcessTerminated) {
          // iOS stops web views when memory is short. Start this one again.
          _ready = false;
          unawaited(_page.reload());
        } else {
          _fail(e.description);
        }
      }));
      await _page.addJavaScriptChannel('Talim', onMessageReceived: (m) => _hear(m.message));
      await _page.loadFlutterAsset('assets/talim-3d/stage.html');
    } catch (e) {
      _fail(e);
    }
  }

  void _fail(Object why) {
    debugPrint('3D guide: $why');
    if (!_gone) _onMessage('{"failed":true}');
  }

  void _hear(String message) {
    if (_gone) return;
    if ((jsonDecode(message) as Map)['loaded'] == true) {
      _ready = true;
      _run('begin(${jsonEncode(_settings())})');
    } else {
      _onMessage(message);
    }
  }

  void _run(String script) {
    if (!_ready || _gone) return;
    unawaited(_page.runJavaScript(script).catchError((Object e) => debugPrint('3D guide: $e')));
  }

  @override
  void update() => _run('stage.update(${jsonEncode(_settings())})');

  @override
  void drag(String type, Offset at) => _run('stage.drag("$type", ${at.dx}, ${at.dy})');

  @override
  void zoom(double by, Offset at, Offset move, {bool soft = false}) => _run('stage.zoom($by, ${at.dx}, ${at.dy}, ${move.dx}, ${move.dy}, $soft)');

  @override
  void fit() => _run('stage.fit()');

  @override
  void dispose() {
    _run('stage.destroy()');
    _gone = true;
  }
}

class _NoHost implements StageHost {
  @override
  final Widget view = const SizedBox.expand();

  @override
  void update() {}

  @override
  void drag(String type, Offset at) {}

  @override
  void zoom(double by, Offset at, Offset move, {bool soft = false}) {}

  @override
  void fit() {}

  @override
  void dispose() {}
}
