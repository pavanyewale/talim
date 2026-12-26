import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../ui.dart';
import 'host.dart';

enum Angle { free, turn, side, front, back }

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
  final VoidCallback? onDrag;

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
  bool _failed = false;

  void _hear(String message) {
    if (!mounted) return;
    final m = jsonDecode(message) as Map<String, dynamic>;
    if (m['failed'] == true) setState(() => _failed = true);
    if (m['cue'] case final int cue) widget.onCue?.call(cue);
  }

  @override
  void didUpdateWidget(FigureStage old) {
    super.didUpdateWidget(old);
    if (old._settings != widget._settings) _host.update();
  }

  @override
  void dispose() {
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
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (e) => _host.drag('pointerdown', e.localPosition),
          onPanUpdate: (e) {
            _host.drag('pointermove', e.localPosition);
            widget.onDrag?.call();
          },
          onPanEnd: (e) => _host.drag('pointerup', e.localPosition),
          onPanCancel: () => _host.drag('pointerup', Offset.zero),
          child: ExcludeSemantics(child: IgnorePointer(child: _host.view)),
        ),
      ),
    );
  }
}
