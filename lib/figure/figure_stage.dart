import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../ui.dart';
import 'host.dart';

enum Angle { free, turn, side, front, back }

/// Lets buttons zoom a [FigureStage].
class FigureZoom {
  _FigureStageState? _stage;

  void by(double factor) => _stage?._zoomMiddle(factor);
  void reset() => _stage?._fit();
}

/// The animated 3D guide. Drag to turn it.
///
/// The bodies, poses and drawing live in assets/talim-3d. This widget tells
/// them what to show.
class FigureStage extends StatefulWidget {
  const FigureStage({
    super.key,
    required this.id,
    required this.label,
    this.female = false,
    this.barefoot = false,
    this.flip = false,
    this.tall = 175,
    this.muscles,
    this.angle = Angle.turn,
    this.speed = 1,
    this.onCue,
    this.onDrag,
    this.onTap,
    this.zoom,
  });

  final String id, label;
  final bool female, barefoot, flip;
  final double tall, speed;

  /// Muscles to colour in place of the ones this exercise trains.
  final Set<String>? muscles;

  /// [Angle.turn] is the exercise's own three-quarter view.
  final Angle angle;

  /// Which of the three instructions is happening now: 0, 1 or 2.
  final ValueChanged<int>? onCue;
  final VoidCallback? onDrag, onTap;

  /// Turns on zooming: pinch, double tap or scroll to zoom, two fingers to move.
  final FigureZoom? zoom;

  String get _settings => jsonEncode({
        'id': id,
        'gender': female ? 'female' : 'male',
        'bare': barefoot,
        'flip': flip,
        'tall': tall,
        'mus': muscles?.toList(),
        'angle': angle.name,
        'speed': speed,
      });

  @override
  State<FigureStage> createState() => _FigureStageState();
}

class _FigureStageState extends State<FigureStage> {
  late final StageHost _host = createHost(settings: () => widget._settings, onMessage: _hear);
  bool _failed = false, _turning = false, _near = false;
  Offset _tapped = Offset.zero, _last = Offset.zero;
  double _scale = 1;

  @override
  void initState() {
    super.initState();
    widget.zoom?._stage = this;
  }

  void _zoomMiddle(double by) {
    _near = by > 1;
    _host.zoom(by, (context.size ?? Size.zero).center(Offset.zero), Offset.zero, soft: true);
  }

  void _fit() {
    _near = false;
    _host.fit();
  }

  void _start(ScaleStartDetails e) {
    _scale = 1;
    _last = e.localFocalPoint;
    _turning = e.pointerCount < 2;
    if (_turning) _host.drag('pointerdown', _last);
  }

  void _move(ScaleUpdateDetails e) {
    if (_turning) {
      _host.drag('pointermove', e.localFocalPoint);
      widget.onDrag?.call();
    } else {
      _near = true;
      _host.zoom(e.scale / _scale, e.localFocalPoint, e.localFocalPoint - _last);
      _scale = e.scale;
    }
    _last = e.localFocalPoint;
  }

  void _end(ScaleEndDetails _) {
    if (_turning) _host.drag('pointerup', _last);
    _turning = false;
  }

  void _doubleTap() {
    if (_near) return _fit();
    _near = true;
    _host.zoom(2.5, _tapped, Offset.zero, soft: true);
  }

  void _wheel(PointerSignalEvent e) {
    final by = switch (e) {
      PointerScrollEvent() => math.exp(-e.scrollDelta.dy / 400),
      PointerScaleEvent() => e.scale,
      _ => 1.0,
    };
    if (by == 1) return;
    _near = true;
    _host.zoom(by, e.localPosition, Offset.zero);
  }

  void _hear(String message) {
    if (!mounted) return;
    final m = jsonDecode(message) as Map<String, dynamic>;
    if (m['failed'] == true) setState(() => _failed = true);
    if (m['cue'] case final int cue) widget.onCue?.call(cue);
  }

  @override
  void didUpdateWidget(FigureStage old) {
    super.didUpdateWidget(old);
    if (old.zoom != widget.zoom) widget.zoom?._stage = this;
    if (old._settings != widget._settings) _host.update();
  }

  @override
  void dispose() {
    if (widget.zoom?._stage == this) widget.zoom?._stage = null;
    _host.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return Center(child: Text('The 3D guide can’t be shown here.', textAlign: TextAlign.center, style: type(15, color: C.grey)));
    }
    return Semantics(
      image: true,
      label: widget.label,
      child: MouseRegion(
        cursor: SystemMouseCursors.grab,
        child: widget.zoom != null ? _zoomable() : GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onPanStart: (e) => _host.drag('pointerdown', e.localPosition),
          onPanUpdate: (e) {
            _host.drag('pointermove', e.localPosition);
            widget.onDrag?.call();
          },
          onPanEnd: (e) => _host.drag('pointerup', e.localPosition),
          onPanCancel: () => _host.drag('pointerup', Offset.zero),
          child: _picture,
        ),
      ),
    );
  }

  Widget get _picture => ExcludeSemantics(child: IgnorePointer(child: _host.view));

  Widget _zoomable() => Listener(
        onPointerSignal: _wheel,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onScaleStart: _start,
          onScaleUpdate: _move,
          onScaleEnd: _end,
          onDoubleTapDown: (e) => _tapped = e.localPosition,
          onDoubleTap: _doubleTap,
          child: _picture,
        ),
      );
}
