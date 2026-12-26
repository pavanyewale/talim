import 'dart:ui' show Offset;

import 'package:flutter/widgets.dart' show Widget;

export 'host_phone.dart' if (dart.library.js_interop) 'host_web.dart' show createHost;

/// Runs assets/talim-3d/stage.js: in a web view on phones, and directly in the
/// page on the web.
abstract interface class StageHost {
  Widget get view;

  /// Sends the current settings.
  void update();
  void drag(String type, Offset at);
  void dispose();
}
