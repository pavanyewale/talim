import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'host.dart';

StageHost createHost({required String Function() settings, required void Function(String) onMessage}) => _PageHost(settings, onMessage);

@JS('TalimStage.create')
external _Stage _create(web.HTMLElement canvas, String settings, JSFunction say);

extension type _Stage(JSObject _) implements JSObject {
  external void update(String settings);
  external void drag(String type, double x, double y);
  external void zoom(double by, double x, double y, double dx, double dy, bool soft);
  external void fit();
  external void destroy();
}

/// The scripts are loaded once and shared by every screen.
Future<void>? _scripts;

Future<void> _load() async {
  // stage.js uses the engine, which uses the bodies, so the order matters.
  for (final name in const ['body-data', 'talim-3d', 'stage']) {
    final done = Completer<void>();
    final script = web.HTMLScriptElement()
      ..src = ui_web.assetManager.getAssetUrl('assets/talim-3d/$name.js')
      ..onload = ((web.Event _) => done.complete()).toJS
      ..onerror = ((JSAny? _) => done.completeError('Could not load $name.js')).toJS;
    web.document.head!.append(script);
    await done.future;
  }
}

class _PageHost implements StageHost {
  _PageHost(this._settings, this._onMessage);

  final String Function() _settings;
  final void Function(String) _onMessage;
  _Stage? _stage;
  bool _gone = false;

  @override
  late final Widget view = HtmlElementView.fromTagName(
    tagName: 'canvas',
    onElementCreated: (canvas) => unawaited(_open(canvas as web.HTMLElement)),
  );

  Future<void> _open(web.HTMLElement canvas) async {
    try {
      await (_scripts ??= _load());
      if (_gone) return;
      _stage?.destroy();
      _stage = _create(canvas, _settings(), _hear.toJS);
    } catch (e) {
      _scripts = null;
      debugPrint('3D guide: $e');
      if (!_gone) _onMessage('{"failed":true}');
    }
  }

  /// The engine can answer in the middle of a build, so pass it on afterwards.
  void _hear(String message) => scheduleMicrotask(() {
        if (!_gone) _onMessage(message);
      });

  @override
  void update() => _stage?.update(_settings());

  @override
  void drag(String type, Offset at) => _stage?.drag(type, at.dx, at.dy);

  @override
  void zoom(double by, Offset at, Offset move, {bool soft = false}) => _stage?.zoom(by, at.dx, at.dy, move.dx, move.dy, soft);

  @override
  void fit() => _stage?.fit();

  @override
  void dispose() {
    _gone = true;
    _stage?.destroy();
  }
}
