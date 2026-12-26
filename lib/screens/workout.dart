import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../data/plan.dart';
import '../data/store.dart';
import '../data/user.dart';
import '../figure/figure_stage.dart';
import '../ui.dart';
import 'done.dart';

/// Guides one day's plan, set by set, with rests in between.
class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key, required this.weekday});
  final int weekday;

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  late final AppStore _store = StoreScope.read(context);
  late final DayPlan _plan = _store.plan[widget.weekday];
  late final List<PlanStep> _steps = _plan.steps;
  final Map<String, num> _kg = {};
  late final Timer _clock;

  int _i = 0, _set = 1, _left = 0, _full = 60, _cue = 1;
  bool _resting = false, _running = false, _slow = false, _logged = false;

  /// When the running countdown ends. Using a time and not a tick count keeps
  /// it right while the phone is locked.
  DateTime? _ends;
  Angle _angle = Angle.turn;

  PlanStep get _step => _steps[_i];
  Item get _item => _step.item;
  bool get _last => _i == _steps.length - 1 && _set >= _item.sets;
  bool get _rightSide => _item.side && _set.isEven;
  num get _weight => _kg[_item.id] ?? _item.kg!;

  @override
  void initState() {
    super.initState();
    final p = _store.progressFor(widget.weekday);
    if (p != null) {
      _i = p.step;
      _set = p.set;
    }
    _left = _item.secs ?? 0;
    _clock = Timer.periodic(const Duration(milliseconds: 200), (_) => _tick());
    _keepAwake(true);
  }

  @override
  void dispose() {
    _clock.cancel();
    _keepAwake(false);
    super.dispose();
  }

  /// Some browsers refuse this, and training works without it.
  void _keepAwake(bool on) => unawaited(WakelockPlus.toggle(enable: on).catchError((Object _) {}));

  void _count(int seconds) {
    _left = seconds;
    _ends = DateTime.now().add(Duration(seconds: seconds));
  }

  void _tick() {
    final ends = _ends;
    if (ends == null) return;
    final left = math.max(0, (ends.difference(DateTime.now()).inMilliseconds / 1000).ceil());
    if (left == _left && left > 0) return;
    if (left > 0) return setState(() => _left = left);
    HapticFeedback.mediumImpact();
    if (_resting) {
      _begin();
    } else if (_last) {
      setState(() {
        _record();
        _left = 0;
        _running = false;
        _ends = null;
      });
    } else {
      _doneSet();
    }
  }

  void _record() {
    if (_logged) return;
    _logged = _last;
    _store.record(_plan, _step, kg: _item.kg == null ? null : _weight);
  }

  void _go(int i, int set, int rest) {
    setState(() {
      if (i != _i) _angle = Angle.turn;
      _i = i;
      _set = set;
      _resting = rest > 0;
      _running = false;
      _ends = null;
      _cue = 1;
      if (rest > 0) {
        _full = rest;
        _count(rest);
      } else {
        _left = _item.secs ?? 0;
      }
    });
    _store.saveProgress(widget.weekday, i, set);
  }

  void _doneSet() {
    _record();
    if (_set < _item.sets) {
      _go(_i, _set + 1, _step.rest);
    } else if (_i < _steps.length - 1) {
      _go(_i + 1, 1, _plan.yoga ? _step.rest : _item.sets == 1 ? 15 : _step.rest);
    }
  }

  void _begin() => setState(() {
        _resting = false;
        _ends = null;
        _left = _item.secs ?? 0;
        // Yoga flows on by itself, so nobody has to leave a pose to tap.
        if (_plan.yoga && _item.secs != null) {
          _running = true;
          _count(_left);
        }
      });

  void _toggleTimer() => setState(() {
        _running = !_running;
        if (_running) {
          _count(_left);
        } else {
          _ends = null;
        }
      });

  void _skip() {
    if (_i < _steps.length - 1) return _go(_i + 1, 1, 0);
    _finish(record: false);
  }

  void _finish({required bool record}) {
    if (record) _record();
    final navigator = Navigator.of(context);
    if (_store.session(_store.now) == null) return navigator.pop();
    _store.finishToday();
    navigator.pushReplacement(page<void>(DoneScreen(weekday: widget.weekday)));
  }

  void _changeWeight(int by) {
    final next = math.max<num>(0, _weight + by * weightStep(_item.id));
    setState(() => _kg[_item.id] = next);
    _store.setWeight(_item.id, next);
  }

  @override
  Widget build(BuildContext context) {
    final female = _store.user?.gender == Gender.female, move = _item.move;
    final finishing = _last && !_resting && (_item.secs == null || _left == 0);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: Row(
                children: [
                  SizedBox(width: 64, child: Align(alignment: Alignment.centerLeft, child: IconTap(Glyph.close, label: _plan.yoga ? 'Leave yoga' : 'Leave workout', onTap: () => Navigator.of(context).pop()))),
                  Expanded(child: Text('${_step.phase}, ${_i + 1} of ${_steps.length}', textAlign: TextAlign.center, style: type(15, weight: 600, color: C.ink))),
                  SizedBox(
                    width: 64,
                    child: finishing ? null : Tap(onTap: _skip, child: SizedBox(height: 48, child: Center(child: Text('Skip', style: type(15, weight: 600, color: C.ink))))),
                  ),
                ],
              ),
            ),
            ExcludeSemantics(child: _ticks()),
            SizedBox(
              height: stageHeight(context, 336),
              child: FigureStage(
                id: _item.id,
                label: '3D figure doing the ${move.name.toLowerCase()}. Drag to turn it.',
                female: female,
                barefoot: _plan.yoga,
                flip: _rightSide,
                angle: _angle,
                speed: _slow ? .4 : 1,
                onCue: (c) {
                  if (mounted) setState(() => _cue = c);
                },
                onDrag: () {
                  if (_angle != Angle.free) setState(() => _angle = Angle.free);
                },
              ),
            ),
            _viewControls(),
            Expanded(child: _resting ? _restSheet() : _workSheet(finishing)),
          ],
        ),
      ),
    );
  }

  Widget _ticks() => Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
        child: Row(
          children: [
            for (var k = 0; k < _steps.length; k++)
              Expanded(
                child: Container(
                  height: 5,
                  margin: EdgeInsets.only(left: k == 0 ? 0 : _steps[k].phase != _steps[k - 1].phase ? 12 : 4),
                  decoration: BoxDecoration(color: k < _i ? C.ink : k == _i ? C.hot : C.track, borderRadius: BorderRadius.circular(3)),
                ),
              ),
          ],
        ),
      );

  Widget _viewControls() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Container(
                  decoration: BoxDecoration(color: C.chip, borderRadius: BorderRadius.circular(22)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (a, name) in const [(Angle.turn, '3D'), (Angle.side, 'Side'), (Angle.front, 'Front'), (Angle.back, 'Back')])
                        Tap(
                          onTap: () => setState(() => _angle = a),
                          selected: _angle == a,
                          label: '$name view',
                          radius: 22,
                          color: _angle == a ? C.white : Colors.transparent,
                          child: Container(
                            height: 44,
                            constraints: const BoxConstraints(minWidth: 60),
                            child: Center(widthFactor: 1, child: Text(name, style: type(14, weight: 600, color: _angle == a ? C.ink : C.softer))),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Tap(
              onTap: () => setState(() => _slow = !_slow),
              selected: _slow,
              radius: 22,
              color: _slow ? C.ink : C.chip,
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Center(widthFactor: 1, child: Text('Slow', style: type(14, weight: 600, color: _slow ? C.white : C.ink))),
              ),
            ),
          ],
        ),
      );

  String get _setLabel {
    if (_item.side) return _rightSide ? 'Right side' : 'Left side';
    if (_item.sets == 1) return _item.secs == null ? '1 set' : 'Time left';
    return '${_plan.yoga ? 'Round' : 'Set'} $_set of ${_item.sets}';
  }

  Widget _workSheet(bool finishing) {
    final x = _item, move = x.move, timed = x.secs != null;
    final String button;
    if (finishing) {
      button = _plan.yoga ? 'Finish yoga' : 'Finish workout';
    } else if (timed) {
      button = _running ? 'Pause' : _left < x.secs! ? 'Resume' : 'Start timer';
    } else {
      button = 'Done, ${x.reps} reps';
    }
    return Sheet(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
            child: SizedBox(
              height: 46,
              child: Row(
                children: [
                  Text(_setLabel, style: type(16, weight: 700, color: C.ink)),
                  const SizedBox(width: 10),
                  if (x.sets > 1) ExcludeSemantics(child: Row(spacing: 6, children: [for (var k = 1; k <= x.sets; k++) _dot(k)])),
                  const Spacer(),
                  if (timed)
                    Text(clock(_left), semanticsLabel: '$_left seconds', textScaler: TextScaler.noScaling, style: type(34, weight: 750, width: 115, color: C.ink, tabular: true))
                  else if (x.kg != null)
                    _weightPicker(),
                ],
              ),
            ),
          ),
          PillButton(button, onTap: finishing ? () => _finish(record: !timed) : timed ? _toggleTimer : _doneSet),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(move.name, style: heading(26))),
          const SizedBox(height: 4),
          Row(
            children: [
              Container(width: 9, height: 9, decoration: const BoxDecoration(color: C.hot, shape: BoxShape.circle)),
              const SizedBox(width: 7),
              Expanded(child: Text('${move.label}, ${_plan.yoga ? move.gear : move.gear.toLowerCase()}', style: type(14, color: C.grey))),
            ],
          ),
          const SizedBox(height: 12),
          for (final (k, text) in [move.setup, move.out, move.back].indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 18, child: Text('${k + 1}', style: _cueStyle(k))),
                  Expanded(child: Text(text, style: _cueStyle(k))),
                ],
              ),
            ),
          const SizedBox(height: 5),
          Text(move.watch, style: type(14, line: 19, color: C.grey)),
        ],
      ),
    );
  }

  TextStyle _cueStyle(int k) => type(15, line: 20, weight: _cue == k ? 650 : 450, color: _cue == k ? C.hotText : C.ink);

  Widget _dot(int k) {
    final color = k < _set ? C.ink : k == _set ? C.hot : null;
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color, border: Border.all(width: 2, color: color ?? const Color(0xFF9AA4AD))),
    );
  }

  Widget _weightPicker() {
    Widget button(String sign, String label, int by) => Tap(
          onTap: () => _changeWeight(by),
          label: label,
          radius: 22,
          child: SizedBox(width: 44, height: 44, child: Center(child: Text(sign, style: type(22, color: C.ink)))),
        );
    return Container(
      decoration: BoxDecoration(color: C.ground, borderRadius: BorderRadius.circular(22)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button('−', 'Less weight', -1),
          SizedBox(width: 60, child: Text('$_weight kg', textAlign: TextAlign.center, maxLines: 1, style: type(16, weight: 700, color: C.ink, tabular: true))),
          button('+', 'More weight', 1),
        ],
      ),
    );
  }

  Widget _restSheet() {
    final x = _item;
    final next = x.side
        ? ', ${_rightSide ? 'right' : 'left'} side'
        : x.sets > 1
            ? ', ${_plan.yoga ? 'round' : 'set'} $_set of ${x.sets}'
            : '';
    return Sheet(
      bottom: Row(
        spacing: 10,
        children: [
          SizedBox(
            width: 112,
            child: PillButton('+15 s', light: true, onTap: () => setState(() {
                  _count(_left + 15);
                  _full = math.max(_full, _left);
                })),
          ),
          Expanded(child: PillButton('Start now', onTap: _begin)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(_plan.yoga ? 'Get ready' : 'Rest', style: type(18, weight: 700, line: 24, color: C.ink))),
          Text(clock(_left), semanticsLabel: '$_left seconds left', textScaler: TextScaler.noScaling, style: type(104, weight: 750, width: 122, line: 108, spacing: -3, color: C.ink, tabular: true)),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(value: (_left / _full).clamp(0, 1), minHeight: 6, color: C.hot, backgroundColor: C.line, semanticsLabel: 'Rest left'),
          ),
          const SizedBox(height: 20),
          Text('Next: ${x.move.name}$next', style: type(18, weight: 700, color: C.ink)),
          const SizedBox(height: 4),
          Text(x.move.watch, style: type(15, line: 20, color: C.grey)),
        ],
      ),
    );
  }
}
