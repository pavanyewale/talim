import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../data/moves.dart';
import 'body.dart';
import 'motions.dart';
import 'renderer.dart';
import 'scene.dart';

enum Angle { free, turn, side, front, back }

/// The animated 3D guide. Drag to turn it.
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
  });

  final String id, label;
  final bool female, barefoot, flip;
  final double tall, speed;

  /// Muscles to colour in place of the ones this exercise trains.
  final Set<String>? muscles;

  /// [Angle.turn] is the exercise's own three-quarter view.
  final Angle angle;
  final ValueChanged<int>? onCue;
  final VoidCallback? onDrag;

  @override
  State<FigureStage> createState() => _FigureStageState();
}

class _FigureStageState extends State<FigureStage>
    with SingleTickerProviderStateMixin {
  final _renderer = FigureRenderer();
  final _frame = ValueNotifier(0);
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  double _phase = 0, _sway = 0, _yaw = 0, _yawTo = 0, _pitch = .17;
  late double _tall = widget.tall;
  double _cost = 0;
  int _cue = -1;
  bool _still = false, _dragging = false;

  Motion get _motion => motions[widget.id] ?? motions['idle']!;

  @override
  void initState() {
    super.initState();
    _yaw = _yawTo = _motion.cam.$1;
    _ticker.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    if (_still) _phase = .3;
  }

  @override
  void didUpdateWidget(FigureStage old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id || old.flip != widget.flip) {
      _phase = _still ? .3 : 0;
      _sway = 0;
      _cue = -1;
    }
    if (old.id != widget.id) _yaw = _yawTo = _motion.cam.$1;
    if (old.angle != widget.angle || old.id != widget.id) {
      switch (widget.angle) {
        case Angle.free:
          break;
        case Angle.turn:
          _yawTo = _motion.cam.$1;
          _pitch = .17;
        case Angle.side:
          _yawTo = -math.pi / 2;
          _pitch = .08;
        case Angle.front:
          _yawTo = 0;
          _pitch = .08;
        case Angle.back:
          _yawTo = -math.pi;
          _pitch = .08;
      }
    }
    _frame.value++;
  }

  void _tick(Duration now) {
    // About 60 frames a second, or 30 where drawing is slow.
    final gap = (now - _last).inMicroseconds / 1e6;
    if (gap < (_cost > 8 ? .030 : .0145)) return;
    _last = now;
    final dt = math.min(gap, .1);
    var changed = false;
    if (!_still) {
      _phase += dt * widget.speed / _motion.seconds;
      _sway += dt * .5;
      changed = true;
    }
    final turn = _yawTo - _yaw;
    if (turn.abs() > .002) {
      _yaw += _still || _dragging ? turn : turn * math.min(1, dt * 7);
      changed = true;
    }
    final grow = widget.tall - _tall;
    if (grow.abs() > .05) {
      _tall += _still ? grow : grow * math.min(1, dt * 8);
      changed = true;
    }
    if (_motion.fn == null) {
      final cue = _phase % 1 < .5 ? 1 : 2;
      if (cue != _cue) {
        _cue = cue;
        widget.onCue?.call(cue);
      }
    }
    if (changed) _frame.value++;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final clock = Stopwatch()..start();
    final scene = buildScene(
      widget.id,
      phase: _phase,
      female: widget.female,
      barefoot: widget.barefoot,
      flip: widget.flip,
      tall: _tall,
      muscles: widget.muscles,
    );
    final m = _motion;
    _renderer.paint(
        canvas,
        size,
        scene,
        CameraView(m.cam,
            yaw: _yaw + (_still ? 0 : math.sin(_sway) * .10),
            pitch: _pitch,
            depth: m.depth));
    _cost += (clock.elapsedMicroseconds / 1000 - _cost) * .1;
  }

  void _drag(DragUpdateDetails e) {
    _yaw = _yawTo = _yaw - e.delta.dx * .011;
    _pitch = (_pitch + e.delta.dy * .006).clamp(.02, .75);
    _frame.value++;
    widget.onDrag?.call();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: widget.label,
        child: MouseRegion(
          cursor: SystemMouseCursors.grab,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (_) => _dragging = true,
            onPanEnd: (_) => _dragging = false,
            onPanCancel: () => _dragging = false,
            onPanUpdate: _drag,
            child: RepaintBoundary(
              child: ClipRect(
                child: CustomPaint(
                  painter: _FigurePainter(_paint, _frame),
                  size: Size.infinite,
                ),
              ),
            ),
          ),
        ),
      );
}

/// How far into the rep the figure is, from 0 to 1, at [p] of the cycle.
double repProgress(double p, {required bool hold}) {
  double ease(double x) => x * x * (3 - 2 * x);
  final (inFrom, inTo, outFrom, outTo) =
      hold ? (.04, .30, .78, .97) : (.07, .45, .54, .93);
  if (p < inFrom || p >= outTo) return 0;
  if (p < inTo) return ease((p - inFrom) / (inTo - inFrom));
  if (p < outFrom) return 1;
  return 1 - ease((p - outFrom) / (outTo - outFrom));
}

/// Builds every solid for one moment of an exercise.
Scene buildScene(
  String id, {
  required double phase,
  bool female = false,
  bool barefoot = false,
  bool flip = false,
  double tall = 175,
  Set<String>? muscles,
}) {
  final m = motions[id] ?? motions['idle']!;
  final u = m.fn != null
      ? 0.0
      : repProgress(phase % 1, hold: moves[id]?.isYoga ?? false);
  final joints = solvePose(m.at(u, phase), female: female);
  final props = Scene()..tall = tall;
  m.prop?.call(props, joints, u, phase);
  final body = Scene();
  drawBody(body, joints, muscles ?? moves[id]?.muscles ?? const {},
      female: female, barefoot: barefoot);
  final grow = id == 'measure' ? tall / 180 : 1.0;
  final scene = Scene();
  for (final s in props.solids) {
    scene.solids.add(flip ? s.mirrored() : s);
  }
  for (final s in body.solids) {
    final t = grow == 1 ? s : s.scaled(grow);
    scene.solids.add(flip ? t.mirrored() : t);
  }
  return scene;
}

class _FigurePainter extends CustomPainter {
  _FigurePainter(this.draw, Listenable repaint) : super(repaint: repaint);
  final void Function(Canvas, Size) draw;

  @override
  void paint(Canvas canvas, Size size) => draw(canvas, size);

  @override
  bool shouldRepaint(_FigurePainter old) => true;
}
