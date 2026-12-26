import 'dart:math' as math;

import 'moves.dart';
import 'plan.dart';

typedef SetLog = ({int? reps, int? secs, num? kg});

/// The sets done of one exercise.
class ExerciseLog {
  ExerciseLog(this.id, {this.side = false, this.seconds = 0, List<SetLog>? sets}) : sets = sets ?? [];

  final String id;
  final bool side;

  /// Estimated time spent, rests included.
  int seconds;
  final List<SetLog> sets;

  String get name => moves[id]?.name ?? id;
  int get minutes => math.max(1, (seconds / 60).round());

  /// "3 sets: 10, 10, 8 reps at 40 kg"
  String detail({required bool yoga}) {
    final first = sets.first, n = sets.length;
    if (first.secs != null) {
      if (side) {
        return n < 2 ? '${first.secs} s, one side' : '${n ~/ 2} × ${first.secs} s each side';
      }
      return n == 1 ? '' : '$n ${yoga ? 'holds' : 'rounds'} of ${first.secs} s';
    }
    final weights = {for (final s in sets) s.kg ?? 0}..remove(0);
    final at = switch (weights.length) {
      0 => '',
      1 => ' at ${weights.first} kg',
      _ => ' at ${weights.reduce(math.min)} to ${weights.reduce(math.max)} kg',
    };
    return '$n ${n == 1 ? 'set' : 'sets'}: ${sets.map((s) => s.reps).join(', ')} reps$at';
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'side': side,
        'seconds': seconds,
        'sets': [
          for (final s in sets) {'reps': ?s.reps, 'secs': ?s.secs, 'kg': ?s.kg}
        ],
      };

  factory ExerciseLog.fromJson(Map<String, dynamic> j) => ExerciseLog(
        j['id'] as String,
        side: j['side'] as bool,
        seconds: j['seconds'] as int,
        sets: [
          for (final s in j['sets'] as List)
            (reps: s['reps'] as int?, secs: s['secs'] as int?, kg: s['kg'] as num?)
        ],
      );
}

/// Everything done on one calendar day.
class Session {
  Session({required this.weekday, required this.focus, required this.yoga, this.finished = false, this.mood = 1, List<ExerciseLog>? items})
      : items = items ?? [];

  /// The plan day that was trained, which can differ from the calendar day.
  int weekday;
  String focus;
  bool yoga, finished;

  /// 0 too easy, 1 just right, 2 too hard.
  int mood;
  final List<ExerciseLog> items;

  int get minutes => math.max(1, (items.fold(0, (t, x) => t + x.seconds) / 60).round());
  int get sets => items.fold(0, (t, x) => t + x.sets.length);
  int get reps => items.fold(0, (t, x) => t + x.sets.fold(0, (n, s) => n + (s.reps ?? 0)));

  /// Kilos lifted. Dumbbells count twice, one for each hand.
  int get volume => items
      .fold<num>(0, (t, x) => t + x.sets.fold<num>(0, (n, s) => n + (s.reps ?? 0) * (s.kg ?? 0)) * (dumbbellMoves.contains(x.id) ? 2 : 1))
      .round();
  Set<String> get muscles => {for (final x in items) ...?moves[x.id]?.muscles};

  Map<String, Object?> toJson() => {
        'weekday': weekday,
        'focus': focus,
        'yoga': yoga,
        'finished': finished,
        'mood': mood,
        'items': [for (final x in items) x.toJson()],
      };

  factory Session.fromJson(Map<String, dynamic> j) => Session(
        weekday: j['weekday'] as int,
        focus: j['focus'] as String,
        yoga: j['yoga'] as bool,
        finished: j['finished'] as bool,
        mood: j['mood'] as int,
        items: [for (final x in j['items'] as List) ExerciseLog.fromJson(x as Map<String, dynamic>)],
      );
}
