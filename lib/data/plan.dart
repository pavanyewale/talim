import 'dart:math' as math;

import 'moves.dart';
import 'user.dart';

/// One line of a day's plan: an exercise with its sets and reps or seconds.
class Item {
  const Item(this.id, this.sets, {this.reps, this.secs, this.kg, this.side = false});

  final String id;
  final int sets;
  final int? reps, secs, kg;

  /// Sets alternate left and right.
  final bool side;

  Move get move => moves[id]!;

  Item copyWith({int? reps, int? secs, int? kg}) => Item(id, sets,
      reps: reps ?? this.reps, secs: secs ?? this.secs, kg: kg ?? this.kg, side: side);

  /// "3 × 10", "2 × 30 s" or "5 min".
  String get dose {
    final s = secs;
    if (s == null) return '$sets × $reps';
    if (side) return '${sets == 2 ? '' : '${sets ~/ 2} × '}$s s each side';
    if (sets > 1) return '$sets × $s s';
    return s < 60 ? '$s s' : s % 60 == 0 ? '${s ~/ 60} min' : '${s ~/ 60}:${'${s % 60}'.padLeft(2, '0')} min';
  }

  int get workSeconds => secs ?? reps! * 4;
}

class Phase {
  const Phase(this.name, this.items, this.rest);
  final String name;
  final List<Item> items;

  /// Seconds of rest between sets.
  final int rest;

  int get minutes {
    var t = 0;
    for (final x in items) {
      t += x.sets * x.workSeconds;
      if (!(x.secs != null && x.sets == 1)) t += x.sets * rest;
    }
    return math.max(1, (t / 60).round());
  }
}

/// An exercise in the order it is done, with the phase it belongs to.
typedef PlanStep = ({Item item, String phase, int rest});

class DayPlan {
  const DayPlan(this.weekday, this.focus, this.hero, this.warmUp, this.work,
      this.coolDown, {this.yoga = false});

  /// 0 is Monday.
  final int weekday;
  final String focus, hero;
  final List<Item> warmUp, work, coolDown;
  final bool yoga;

  String get day => dayNames[weekday];
  bool get isRest => focus.startsWith('Rest');
  bool get isLight => RegExp('cardio|play|Rest|Walk').hasMatch(focus);

  List<Phase> get phases => [
        if (warmUp.isNotEmpty) Phase('Warm-up', warmUp, yoga ? 8 : 15),
        if (work.isNotEmpty) Phase(yoga ? 'Poses' : 'Workout', work, yoga ? 8 : 60),
        if (coolDown.isNotEmpty) Phase('Cool-down', coolDown, yoga ? 8 : 10),
      ];

  int get minutes => phases.fold(0, (t, p) => t + p.minutes);

  List<PlanStep> get steps => [
        for (final p in phases)
          for (final x in p.items) (item: x, phase: p.name, rest: p.rest)
      ];

  Set<String> get muscles =>
      {for (final x in work.isEmpty ? coolDown : work) ...x.move.muscles};

  DayPlan mapItems(Item Function(Item) f) => DayPlan(weekday, focus, hero,
      warmUp.map(f).toList(), work.map(f).toList(), coolDown.map(f).toList(),
      yoga: yoga);
}

const dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const levelNames = ['Beginner', 'Intermediate', 'Pro'];

// ---------------------------------------------------------- building blocks

Item _reps(String id, int sets, int reps, [int? kg]) => Item(id, sets, reps: reps, kg: kg);
Item _secs(String id, int sets, int secs) => Item(id, sets, secs: secs);
Item _mins(String id, int minutes) => Item(id, 1, secs: minutes * 60);
Item _sides(String id, int rounds, int secs) => Item(id, rounds * 2, secs: secs, side: true);

/// Starting weight as a share of body weight.
const _load = {
  'legpress': .8, 'pulldown': .4, 'row': .4, 'legext': .25, 'pushdown': .15,
  'press': .08, 'raise': .04, 'curl': .07, 'lunge': .06, 'bsquat': .5,
  'bench': .4, 'rdl': .4,
};
const _dumbbell = {'press', 'raise', 'curl', 'lunge'};
const barbellMoves = {'bsquat', 'bench', 'rdl'};
const _lower = {'legpress', 'legext', 'bsquat', 'rdl', 'lunge'};

/// A careful starting weight, or null for moves without one.
int? startingWeight(UserProfile u, String id) {
  final share = _load[id];
  if (share == null) return null;
  final band = u.band, minor = u.age < 18;
  final byAge = switch (band) {
    AgeBand.teen => .5,
    AgeBand.youth => .7,
    AgeBand.adult => 1.0,
    AgeBand.mid => .8,
    AgeBand.senior => .6,
    _ => .5,
  };
  final byLevel = minor ? 1.0 : const [1.0, 1.4, 1.8][u.level];
  final byGender = minor || u.gender != Gender.female
      ? (minor || u.gender == Gender.male ? 1.0 : _lower.contains(id) ? .85 : .7)
      : _lower.contains(id) ? .85 : .7;
  final v = (u.kg ?? 0) * share * byAge * byLevel * byGender;
  if (_dumbbell.contains(id)) return math.max(2, math.min(v.floor(), band == AgeBand.teen ? 4 : 40));
  if (barbellMoves.contains(id)) return math.max(20, (v / 5).floor() * 5);
  return math.max(10, (v / 5).floor() * 5);
}

/// How much the +/- buttons change a weight.
int weightStep(String id) => _dumbbell.contains(id) ? 1 : 5;

// -------------------------------------------------------------------- plans

/// Builds the seven days for this person.
List<DayPlan> makePlan(UserProfile u) {
  switch (u.kind) {
    case Training.gym:
      return _gymWeek(u);
    case Training.yoga:
      return _yogaWeek(u);
    case Training.both:
      final gym = _gymWeek(u), yoga = _yogaWeek(u);
      final light = [for (var i = 0; i < 6; i++) if (gym[i].isLight) i];
      // Six hard gym days leave no gap, so yoga takes the core day and Saturday.
      final swap = light.isEmpty ? const [3, 5] : light;
      return [for (var i = 0; i < 7; i++) swap.contains(i) ? yoga[i] : gym[i]];
  }
}

List<DayPlan> _gymWeek(UserProfile u) {
  final band = u.band, level = u.level;
  Item r(String id, int sets, int reps) => _reps(id, sets, reps, startingWeight(u, id));
  List<Item> stretch(int n) => [_secs('fold', n, 30), _secs('quad', n, 30), _secs('child', n, 30)];
  DayPlan day(int i, String focus, String hero, List<Item> w, List<Item> m, List<Item> c) =>
      DayPlan(i, focus, hero, w, m, c);
  DayPlan rest(int i) => day(i, 'Rest and stretch', 'child', const [], const [], stretch(2));

  switch (band) {
    case AgeBand.young:
    case AgeBand.child:
      final n = level == 2 ? 3 : 2;
      final warm = [_secs('jacks', 2, 30), _secs('march', 2, 30)];
      DayPlan play(int i) => day(i, 'Move and play', 'jacks', [_secs('march', 2, 30)],
          [_secs('jacks', 3, 30), r('squat', 2, 10), _secs('balance', 2, 20)], [_secs('child', 2, 20)]);
      return [
        day(0, 'Whole body', 'pushup', warm,
            [r('squat', n, 12), r('pushup', n, 6 + level * 2), r('bridge', n, 12), _secs('plank', n, 15 + level * 5)], stretch(1)),
        play(1),
        day(2, 'Whole body', 'bridge', warm,
            [r('squat', n, 12), r('bridge', n, 12), r('crunch', n, 10), _secs('balance', n, 20)], stretch(1)),
        play(3),
        day(4, 'Whole body', 'squat', warm,
            [r('squat', n, 12), r('pushup', n, 6 + level * 2), r('crunch', n, 10), _secs('plank', n, 15 + level * 5)], stretch(1)),
        play(5),
        rest(6),
      ];
    case AgeBand.teen:
    case AgeBand.youth:
      final n = level == 2 ? 3 : 2, older = band == AgeBand.youth;
      final warm = [_secs('jacks', 2, 30), _secs('march', 2, 30), r('squat', 1, 12)];
      DayPlan full(int i, String hero, List<Item> m) =>
          day(i, 'Whole body', hero, warm, m.take(level > 0 ? 5 : 4).toList(), stretch(1));
      DayPlan cardio(int i) => day(i, 'Easy cardio', 'bike', const [],
          [_mins('bike', 10 + level * 5), _secs('march', 3, 30)], stretch(1));
      return [
        older
            ? full(0, 'legpress', [r('legpress', n, 15), r('row', n, 15), r('pushup', n, 10), _secs('plank', n, 30), r('curl', n, 15)])
            : full(0, 'lunge', [r('lunge', n, 12), r('pushup', n, 8), r('bridge', n, 15), _secs('plank', n, 25), r('curl', n, 15)]),
        cardio(1),
        older
            ? full(2, 'pulldown', [r('squat', n, 15), r('pulldown', n, 15), r('press', n, 15), r('crunch', n, 12), r('bridge', n, 15)])
            : full(2, 'squat', [r('squat', n, 15), r('raise', n, 15), r('bridge', n, 15), r('crunch', n, 12), r('pushup', n, 8)]),
        cardio(3),
        older
            ? full(4, 'row', [r('lunge', n, 12), r('row', n, 15), r('pushup', n, 10), _secs('plank', n, 30), r('raise', n, 15)])
            : full(4, 'pushup', [r('lunge', n, 12), r('pushup', n, 8), r('curl', n, 15), _secs('plank', n, 25), r('bridge', n, 15)]),
        cardio(5),
        rest(6),
      ];
    case AgeBand.senior:
      final n = level == 2 ? 3 : 2;
      final warm = [_mins('walk', 5), _secs('march', 2, 30)];
      DayPlan strong(int i, String hero, List<Item> m) => day(i, 'Strength and balance', hero, warm,
          [...m.take(level > 0 ? 4 : 3), _secs('balance', 2, 30)], stretch(1));
      DayPlan walk(int i) => day(i, 'Walk and balance', 'walk', [_secs('march', 2, 30)],
          [_mins('walk', 10 + level * 5), _secs('balance', 2, 30)], stretch(1));
      return [
        strong(0, 'sitstand', [r('sitstand', n, 8), r('row', n, 12), r('bridge', n, 10), r('legpress', n, 12)]),
        walk(1),
        strong(2, 'row', [r('sitstand', n, 8), r('row', n, 12), r('press', n, 10), r('bridge', n, 10)]),
        walk(3),
        strong(4, 'legpress', [r('legpress', n, 12), r('pulldown', n, 12), r('sitstand', n, 8), r('curl', n, 12)]),
        walk(5),
        rest(6),
      ];
    case AgeBand.adult:
    case AgeBand.mid:
      final mid = band == AgeBand.mid, soft = u.needsLowImpact;
      final cardio = soft ? 'bike' : 'walk', squat = mid ? 'legpress' : 'bsquat';
      List<Item> warm(Item x) => [_mins(cardio, mid ? 8 : 5), x];
      DayPlan easy(int i, int minutes) => day(i, 'Easy cardio', cardio, [_secs('march', 2, 30)],
          [_mins(cardio, minutes), if (mid) _secs('balance', 2, 30)], stretch(1));
      if (level == 0) {
        final w = warm(r('squat', 1, 10));
        return [
          day(0, 'Full body', 'legpress', w, [r('legpress', 2, 12), r('row', 2, 12), r('press', 2, 12), _secs('plank', 2, 20)], stretch(1)),
          easy(1, 20),
          day(2, 'Full body', 'pulldown', w, [r('legext', 2, 12), r('pulldown', 2, 12), r('bridge', 2, 12), r('crunch', 2, 10)], stretch(1)),
          easy(3, 20),
          day(4, 'Full body', 'row', w, [r('legpress', 2, 12), r('row', 2, 12), r('curl', 2, 12), _secs('plank', 2, 20)], stretch(1)),
          easy(5, 25),
          rest(6),
        ];
      }
      if (level == 1) {
        final upper = warm(_secs('circles', 2, 30)), legs = warm(r('squat', 2, 12));
        return [
          day(0, 'Upper body', 'bench', upper, [r('bench', 3, 10), r('row', 3, 10), r('press', 3, 10), r('curl', 3, 12)], stretch(1)),
          day(1, 'Legs', squat, legs, [r(squat, 3, 10), r('rdl', 3, 10), r('legext', 3, 12), _secs('plank', 3, 30)], stretch(1)),
          easy(2, 25),
          day(3, 'Upper body', 'pulldown', upper, [r('pulldown', 3, 10), r('pushup', 3, 10), r('raise', 3, 12), r('pushdown', 3, 12)], stretch(1)),
          day(4, 'Legs and core', 'legpress', legs, [r('legpress', 3, 10), r('lunge', 3, 10), r('bridge', 3, 12), r('crunch', 3, 15)], stretch(1)),
          easy(5, 30),
          rest(6),
        ];
      }
      final jump = _secs(soft || mid ? 'march' : 'jacks', 2, 30), arms = _secs('circles', 2, 30);
      final front = [_secs('cobra', 2, 30), _secs('child', 2, 30)];
      final legs = [_secs('quad', 2, 30), _secs('fold', 2, 30)];
      return [
        day(0, 'Chest and shoulders', 'bench', warm(arms), [r('bench', 4, 8), r('press', 3, 10), r('pushup', 3, 12), r('raise', 3, 12), r('pushdown', 3, 12)], front),
        day(1, 'Back and biceps', 'pulldown', warm(arms), [r('pulldown', 4, 10), r('row', 3, 10), r('rdl', 3, 10), r('curl', 3, 12)], [_secs('child', 2, 30), _secs('fold', 2, 30)]),
        day(2, 'Legs', squat, warm(r('squat', 2, 12)), [if (!mid) r('bsquat', 4, 8), r('legpress', 3, 10), r('legext', 3, 12), r('lunge', 3, 10)], legs),
        day(3, 'Core and mobility', 'plank', warm(jump), [_secs('plank', 3, 40), r('crunch', 3, 15), r('pushup', 3, 10)], [...front, _secs('fold', 2, 30)]),
        day(4, 'Upper body', 'row', [jump, arms], [r('row', 4, 10), r('press', 3, 10), r('pulldown', 3, 10), r('curl', 3, 12), r('pushdown', 3, 12)], front),
        day(5, 'Legs and core', 'legpress', warm(r('squat', 2, 12)), [r('legpress', 4, 10), r('rdl', 3, 10), r('lunge', 3, 10), r('crunch', 3, 15), _secs('plank', 3, 40)], legs),
        rest(6),
      ];
  }
}

List<DayPlan> _yogaWeek(UserProfile u) {
  final level = u.level, band = u.band;
  DayPlan day(int i, String focus, String hero, List<Item> w, List<Item> m, List<Item> c) =>
      DayPlan(i, focus, hero, w, m, c, yoga: true);

  if (band == AgeBand.senior) {
    final hold = 20 + level * 5, n = level == 0 ? 1 : 2;
    final warm = [_secs('breathe', 1, 60), _secs('chaircat', 2, 30)];
    final calm = [_secs('chairfold', 2, 20), _secs('chairarms', 2, 20)];
    // Everyone sits on the chair here; seated floor breathing needs level 1.
    final start = level == 0 ? [_secs('chairarms', 2, 30), _secs('chaircat', 2, 30)] : warm;
    DayPlan seated(int i) => day(i, 'Chair yoga', 'chairtwist', start,
        [_secs('chairarms', 2, hold), _sides('chairtwist', n, hold), _secs('chairfold', 2, hold), if (level > 0) _sides('sidebend', 1, hold)], calm);
    DayPlan steady(int i) => day(i, 'Balance and legs', 'mountain', start,
        [_secs('mountain', 2, hold), _sides('sidebend', n, hold), if (level > 0) _sides('tree', 1, 15 + level * 5), if (level > 1) _sides('warrior1', 1, hold), _sides('chairtwist', 1, hold)], calm);
    return [
      seated(0), steady(1), seated(2), steady(3), seated(4), steady(5),
      day(6, 'Rest and breathe', 'chairarms', const [], const [], [_secs('chairarms', 2, 30), _secs('chaircat', 2, 30), _secs('chairfold', 2, 30)]),
    ];
  }

  final young = band == AgeBand.young || band == AgeBand.child;
  final hold = (young ? 15 : band == AgeBand.teen ? 20 : band == AgeBand.mid ? 25 : 30) + level * (young ? 5 : 10);
  final n = level == 2 ? 2 : 1, sets = level == 0 ? 2 : 3;
  final hard = math.min(hold, young ? 15 : 20 + level * 10);
  final open = [_secs('breathe', 1, young ? 30 : 60), _secs('catcow', 2, 30)];
  final close = [_secs('yogachild', 1, young ? 30 : 60), _secs('corpse', 1, young ? 60 : 120 + level * 60)];
  Item two(String id) => _sides(id, n, hold);
  Item one(String id, [int? secs]) => _secs(id, sets, secs ?? hold);
  return [
    day(0, 'Standing poses', 'warrior2', open, [one('mountain'), two('warrior2'), two('triangle'), one('chairpose', hard)], close),
    day(1, 'Hips and hamstrings', 'downdog', open, [one('downdog'), one('seatfold'), two('triangle'), one('yogabridge')], close),
    day(2, 'Balance', 'tree', open, [one('mountain'), two('tree'), two('sidebend'), two('warrior1')], close),
    day(3, 'Core strength', 'boat', open, [one('yogaplank', hard), one('boat', hard), one('chairpose', hard), one('yogabridge')], close),
    day(4, 'Back and twists', 'yogacobra', open, [one('yogacobra'), two('twist'), one('downdog'), one('seatfold')], close),
    day(5, 'Full practice', 'warrior1', open, [one('downdog'), two('warrior1'), two('warrior2'), two('tree'), if (level > 0) one('boat', hard), two('twist')], close),
    day(6, 'Rest and breathe', 'yogachild', const [], const [], [_secs('breathe', 1, 120), _secs('yogachild', 1, 60), _secs('corpse', 1, 180)]),
  ];
}

/// Makes one day a little harder or lighter. Only reps and holds change, so a
/// weight never goes up on its own.
DayPlan tuneDay(DayPlan d, int steps, Map<String, int> weights) => d.mapItems((x) {
      final own = x.kg == null ? null : weights[x.id];
      if (!d.work.contains(x) || (x.secs ?? 0) > 120) return x.copyWith(kg: own);
      return x.copyWith(
        reps: x.reps == null ? null : math.max(math.min(x.reps!, 5), x.reps! + steps),
        secs: x.secs == null ? null : math.max(10, x.secs! + steps * 5),
        kg: own,
      );
    });

/// Short reasons for the plan, shown before someone starts.
List<(String, String)> explainPlan(UserProfile u, List<DayPlan> plan) {
  final yoga = u.kind == Training.yoga;
  final byAge = switch (u.band) {
    _ when yoga => switch (u.band) {
        AgeBand.young || AgeBand.child => 'Short holds and simple poses.',
        AgeBand.teen || AgeBand.youth => 'Steady holds, with nothing forced.',
        AgeBand.adult => 'Every pose in the plan is open to you.',
        AgeBand.mid => 'Slightly shorter holds and gentle openings.',
        AgeBand.senior => 'Chair poses and easy balance work.',
      },
    AgeBand.young || AgeBand.child => 'Bodyweight moves only, no heavy lifting.',
    AgeBand.teen => 'Bodyweight first, light dumbbells, higher reps.',
    AgeBand.youth => 'Light machines, higher reps, no barbells.',
    AgeBand.adult => 'Machines and free weights are all open to you.',
    AgeBand.mid => 'Longer warm-ups and balance work.',
    AgeBand.senior => 'Chair and machine moves, with balance work.',
  };
  final gymDays = plan.where((d) => !d.yoga && !d.isLight).toList();
  final yogaDays = plan.where((d) => d.yoga && !d.isRest).toList();
  final String byLevel;
  if (yoga) {
    final secs = [for (final d in yogaDays) for (final x in d.work) x.secs!];
    final lo = secs.reduce(math.min), hi = secs.reduce(math.max);
    byLevel = '${yogaDays.length} yoga days a week, holds of ${lo == hi ? lo : '$lo to $hi'} seconds.';
  } else {
    final sets = [for (final d in gymDays) for (final x in d.work) if (x.reps != null) x.sets];
    final lo = sets.reduce(math.min), hi = sets.reduce(math.max);
    byLevel = '${gymDays.length} strength days${yogaDays.isEmpty ? ' a week' : ' and ${yogaDays.length} yoga days'}, ${lo == hi ? lo : '$lo to $hi'} sets each.';
  }
  return [
    ('Age ${u.age}', byAge),
    (levelNames[u.level], byLevel),
    if (u.age >= 13 && !yoga)
      (
        u.kg == null ? '${u.cm} cm' : '${u.cm} cm, ${u.kg} kg',
        u.kg == null
            ? 'Weights start at the lightest setting.'
            : u.needsLowImpact
                ? 'Light starting weights and low-impact cardio.'
                : 'Light starting weights. Change them any time.'
      ),
  ];
}
