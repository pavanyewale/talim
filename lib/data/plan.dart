import 'dart:math' as math;

import 'moves.dart';
import 'user.dart';

/// One line of a day's plan: an exercise with its sets and reps or seconds.
class Item {
  const Item(this.id, this.sets, {this.reps, this.secs, this.kg, this.side = false});

  final String id;
  final int sets;
  final int? reps, secs;
  final num? kg;

  /// Sets alternate left and right.
  final bool side;

  Move get move => moves[id]!;

  Item copyWith({int? reps, int? secs, num? kg}) => Item(id, sets,
      reps: reps ?? this.reps, secs: secs ?? this.secs, kg: kg ?? this.kg, side: side);

  /// "3 × 10", "2 × 30 s" or "5 min".
  String get dose {
    final s = secs;
    if (s == null) return '$sets × $reps';
    if (side) return '${sets == 2 ? '' : '${sets ~/ 2} × '}$s s each side';
    if (sets > 1) return '$sets × $s s';
    return s % 60 == 0 ? '${s ~/ 60} min' : '$s s';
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
        if (warmUp.isNotEmpty) Phase(yoga ? 'Settle in' : 'Warm-up', warmUp, yoga ? 8 : 15),
        if (work.isNotEmpty) Phase(yoga ? 'Poses' : 'Workout', work, yoga ? 8 : 60),
        if (coolDown.isNotEmpty) Phase(yoga ? 'Relax' : 'Cool-down', coolDown, yoga ? 8 : 10),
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

Item _reps(String id, int sets, int reps, [num? kg]) => Item(id, sets, reps: reps, kg: kg);
Item _secs(String id, int sets, int secs) => Item(id, sets, secs: secs);
Item _mins(String id, int minutes) => Item(id, 1, secs: minutes * 60);
Item _pose(String id, int secs, [int rounds = 1]) {
  final sided = moves[id]!.sided;
  return Item(id, sided ? rounds * 2 : rounds, secs: secs, side: sided);
}

/// Starting weight as a share of body weight.
const _load = {
  'legpress': .8, 'pulldown': .4, 'row': .4, 'legext': .25, 'pushdown': .15,
  'press': .08, 'raise': .04, 'curl': .07, 'lunge': .06, 'bsquat': .5,
  'bench': .4, 'rdl': .4,
};
const dumbbellMoves = {'press', 'raise', 'curl', 'lunge'};
const barbellMoves = {'bsquat', 'bench', 'rdl'};
const _lower = {'legpress', 'legext', 'bsquat', 'rdl', 'lunge'};

/// A careful starting weight, or null for moves without one.
num? startingWeight(UserProfile u, String id) {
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
  if (dumbbellMoves.contains(id)) return math.max(2, math.min(v.floor(), band == AgeBand.teen ? 4 : 40));
  if (barbellMoves.contains(id)) {
    final kg = math.max(20.0, (v / 2.5).floor() * 2.5);
    return kg % 1 == 0 ? kg.toInt() : kg;
  }
  return math.max(10, (v / 5).floor() * 5);
}

/// How much the +/- buttons change a weight.
num weightStep(String id) => dumbbellMoves.contains(id) ? 1 : barbellMoves.contains(id) ? 2.5 : 5;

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
      return [for (var i = 0; i < 7; i++) i == 6 || swap.contains(i) ? yoga[i] : gym[i]];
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
      final jump = soft || mid ? 'march' : 'jacks', arms = _secs('circles', 2, 30);
      final front = [_secs('cobra', 2, 30), _secs('child', 2, 30)];
      final legs = [_secs('quad', 2, 30), _secs('fold', 2, 30)];
      return [
        day(0, 'Chest and shoulders', 'bench', warm(arms), [r('bench', 4, 8), r('press', 3, 10), r('pushup', 3, 12), r('raise', 3, 12), r('pushdown', 3, 12)], front),
        day(1, 'Back and biceps', 'pulldown', warm(arms), [r('pulldown', 4, 10), r('row', 3, 10), r('rdl', 3, 10), r('curl', 3, 12)], [_secs('child', 2, 30), _secs('fold', 2, 30)]),
        day(2, 'Legs', squat, warm(r('squat', 2, 12)), [if (!mid) r('bsquat', 4, 8), r('legpress', 3, 10), r('legext', 3, 12), r('lunge', 3, 10)], legs),
        day(3, 'Core and mobility', 'plank', warm(_secs(jump, 2, 30)), [_secs('plank', 3, 40), r('crunch', 3, 15), r('pushup', 3, 10)], [...front, _secs('fold', 2, 30)]),
        day(4, 'Upper body', 'row', [_secs(jump, 3, 30), arms], [r('row', 4, 10), r('press', 3, 10), r('pulldown', 3, 10), r('curl', 3, 12), r('pushdown', 3, 12)], front),
        day(5, 'Legs and core', 'legpress', warm(r('squat', 2, 12)), [r('legpress', 4, 10), r('rdl', 3, 10), r('lunge', 3, 10), r('crunch', 3, 15), _secs('plank', 3, 40)], legs),
        rest(6),
      ];
  }
}

List<DayPlan> _yogaWeek(UserProfile u) {
  final level = u.level, band = u.band;
  final kid = band == AgeBand.young || band == AgeBand.child, old = band == AgeBand.senior;
  final hold = switch (band) {
    AgeBand.young || AgeBand.child => const [15, 20, 20],
    AgeBand.senior => const [15, 20, 30],
    AgeBand.teen || AgeBand.youth => const [20, 25, 30],
    _ => const [20, 30, 45],
  }[level];
  final rounds = kid ? 2 : old ? 3 : const [2, 3, 3][level];
  DayPlan day(int i, String focus, String hero, List<Item> w, List<String> poses, List<Item> c) =>
      DayPlan(i, focus, hero, w, [for (final id in poses) _pose(id, hold, rounds)], c, yoga: true);

  if (old) {
    final open = [_pose('chairarms', 60), _pose('chairtwist', 20)], close = [_pose('chairarms', 60)];
    DayPlan on(int i, String focus, String hero, List<String> poses) =>
        day(i, focus, hero, open, poses.take(3 + level).toList(), close);
    DayPlan chair(int i) => on(i, 'Chair yoga', 'chairtwist', const ['mountain', 'chairtwist', 'balance', 'sitstand', 'warrior1']);
    DayPlan easy(int i) => on(i, 'Easy stretch', 'chairarms', const ['chairarms', 'chairtwist', 'mountain', 'balance', 'sitstand']);
    return [
      chair(0),
      easy(1),
      on(2, 'Steady balance', 'balance', const ['mountain', 'balance', 'sitstand', 'chairtwist', 'warrior1']),
      easy(3),
      chair(4),
      easy(5),
      day(6, 'Rest and breathe', 'chairarms', const [], const [], open),
    ];
  }

  final open = [_pose('seat', kid ? 20 : 60), _pose('catcow', kid ? 30 : 60)];
  final close = [_pose('twist', 20), _pose('child', kid ? 20 : 45), _pose('savasana', kid ? 30 : const [60, 90, 120][level])];
  DayPlan on(int i, String focus, String hero, List<String> poses) =>
      day(i, focus, hero, open, poses.take(4 + level).toList(), close);
  DayPlan strong(int i, String hero) => on(i, 'Strong and steady', hero, const ['chairp', 'warrior1', 'warrior2', 'plank', 'boat', 'bridge']);
  DayPlan balance(int i) => on(i, kid ? 'Balance game' : 'Balance', 'tree', const ['mountain', 'tree', 'warrior2', 'triangle', 'dog', 'chairp']);
  DayPlan hips(int i) => on(i, 'Open hips and back', 'triangle', const ['dog', 'triangle', 'cobra', 'bridge', 'fold', 'warrior1']);
  DayPlan slow(int i) => on(i, 'Slow stretch', 'cobra', const ['fold', 'cobra', 'bridge', 'child', 'dog', 'triangle']);
  DayPlan animal(int i) => on(i, 'Animal yoga', 'dog', const ['dog', 'cobra', 'tree', 'child', 'warrior2', 'boat']);
  final rest = day(6, 'Rest and breathe', 'seat', const [], const [],
      [_pose('seat', kid ? 30 : 120), _pose('child', kid ? 20 : 60), _pose('savasana', kid ? 30 : 120)]);
  if (kid) return [animal(0), balance(1), animal(2), balance(3), animal(4), slow(5), rest];
  if (level == 0) return [strong(0, 'warrior1'), slow(1), balance(2), slow(3), hips(4), slow(5), rest];
  return [strong(0, 'warrior1'), balance(1), hips(2), slow(3), strong(4, 'warrior2'), level == 2 ? balance(5) : slow(5), rest];
}

/// Makes one day a little harder or lighter. Only reps and holds change, so a
/// weight never goes up on its own.
DayPlan tuneDay(DayPlan d, int steps, Map<String, num> weights) => d.mapItems((x) {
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
  final band = u.band, kid = band == AgeBand.young || band == AgeBand.child;
  final yogaDays = plan.where((d) => d.yoga && d.work.isNotEmpty).toList();
  final size = u.kg == null ? '${u.cm} cm' : '${u.cm} cm, ${u.kg} kg';

  if (u.kind != Training.gym) {
    final both = u.kind == Training.both;
    final hold = [for (final d in yogaDays) for (final x in d.work) x.secs!].reduce(math.max);
    return [
      (
        'Age ${u.age}',
        switch (band) {
          AgeBand.young || AgeBand.child => 'Short, playful holds.',
          AgeBand.teen || AgeBand.youth => 'Gentle holds and plenty of balance.',
          AgeBand.adult => 'The full range of poses.',
          AgeBand.mid => 'The full range of poses. Go at your own pace.',
          AgeBand.senior => 'Chair and standing poses. Nothing on the floor.',
        }
      ),
      if (both) ('Gym and yoga', '${plan.where((d) => !d.yoga).length} gym days and ${yogaDays.length} yoga days a week.'),
      (levelNames[u.level], '${both ? '' : '${yogaDays.length} sessions a week. '}Yoga holds of $hold seconds.'),
      if (both && !kid) (size, u.kg == null ? 'Gym weights start at the lightest setting.' : 'Light starting weights on gym days.'),
    ];
  }

  final strength = plan.where((d) => d.focus != 'Move and play' && d.work.any((x) => x.reps != null)).toList();
  final sets = [for (final d in strength) for (final x in d.work) if (x.reps != null) x.sets];
  final lo = sets.reduce(math.min), hi = sets.reduce(math.max);
  return [
    (
      'Age ${u.age}',
      switch (band) {
        AgeBand.young || AgeBand.child => 'Bodyweight moves only, no heavy lifting.',
        AgeBand.teen => 'Bodyweight first, light dumbbells, higher reps.',
        AgeBand.youth => 'Light machines, higher reps, no barbells.',
        AgeBand.adult => 'Machines and free weights are all open to you.',
        AgeBand.mid => 'Longer warm-ups and balance work.',
        AgeBand.senior => 'Chair and machine moves, with balance on six days.',
      }
    ),
    (levelNames[u.level], '${strength.length} strength days a week, ${lo == hi ? lo : '$lo to $hi'} sets each.'),
    if (!kid)
      (
        size,
        u.kg == null
            ? 'Weights start at the lightest setting.'
            : u.needsLowImpact
                ? 'Light starting weights and low-impact cardio.'
                : 'Light starting weights. Change them any time.'
      ),
  ];
}
