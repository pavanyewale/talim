import 'package:flutter_test/flutter_test.dart';
import 'package:talim/data/moves.dart';
import 'package:talim/data/plan.dart';
import 'package:talim/data/user.dart';
import 'package:talim/figure/body.dart';
import 'package:talim/figure/figure_stage.dart';
import 'package:talim/figure/motions.dart';

UserProfile person({int age = 28, int level = 1, Training kind = Training.gym, Gender gender = Gender.female, int? kg = 60, int cm = 165}) {
  final n = DateTime.now();
  return UserProfile(name: 'Kavya', gender: gender, born: DateTime(n.year - age, n.month, 1), cm: cm, kg: kg, level: level, kind: kind);
}

Iterable<UserProfile> everyone() sync* {
  for (final age in [10, 12, 13, 15, 16, 17, 18, 28, 49, 50, 64, 65, 80]) {
    for (var level = 0; level < 3; level++) {
      for (final kind in Training.values) {
        for (final gender in Gender.values) {
          for (final kg in [null, 30, 60, 140]) {
            yield person(age: age, level: level, kind: kind, gender: gender, kg: kg);
          }
        }
      }
    }
  }
}

void main() {
  test('every profile gets seven complete days', () {
    for (final u in everyone()) {
      final plan = makePlan(u);
      expect(plan.map((d) => d.weekday), [0, 1, 2, 3, 4, 5, 6]);
      expect(explainPlan(u, plan), isNotEmpty);
      for (final d in plan) {
        expect(d.steps, isNotEmpty);
        expect(d.minutes, inInclusiveRange(1, 90), reason: '${u.age} ${u.kind} ${d.focus}');
        expect(motions, contains(d.hero));
        for (final s in d.steps) {
          expect(moves, contains(s.item.id));
          expect(motions, contains(s.item.id));
          expect(s.item.reps == null, s.item.secs != null);
          expect(s.item.move.isYoga && !d.yoga, isFalse);
          if (s.item.side) expect(s.item.sets.isEven, isTrue);
        }
      }
    }
  });

  test('age limits hold', () {
    for (final u in everyone()) {
      final items = [for (final d in makePlan(u)) for (final s in d.steps) s.item];
      final ids = {for (final x in items) x.id};
      if (u.age < 18) expect(ids.intersection(barbellMoves), isEmpty);
      if (u.age < 13) expect(items.every((x) => x.kg == null), isTrue);
      if (u.age >= 50) expect(ids, isNot(contains('jacks')));
      if (u.age >= 65) expect(ids.intersection({'jacks', 'pushup', 'plank', 'yogaplank', 'boat', 'downdog'}), isEmpty);
    }
  });

  test('both mixes gym and yoga days', () {
    for (final u in everyone().where((u) => u.kind == Training.both)) {
      final plan = makePlan(u);
      expect(plan.where((d) => d.yoga && !d.isRest), isNotEmpty);
      expect(plan.where((d) => !d.yoga && !d.isRest), isNotEmpty);
    }
  });

  test('tuning changes reps and holds, never weights', () {
    final day = makePlan(person())[0];
    final up = tuneDay(day, 2, const {});
    expect(up.work[0].reps, day.work[0].reps! + 2);
    expect(up.work[0].kg, day.work[0].kg);
    expect(up.warmUp[0].secs, day.warmUp[0].secs);
    expect(tuneDay(day, 0, const {'bench': 55}).work[0].kg, 55);
  });

  test('ages and dates', () {
    expect(ageOn(DateTime(2008, 12, 28), DateTime(2026, 12, 27)), 17);
    expect(ageOn(DateTime(2008, 12, 27), DateTime(2026, 12, 27)), 18);
    expect(validBirthDate(31, 2, 2000), isNull);
    expect(validBirthDate(1, 1, 2030, now: DateTime(2026)), isNull);
  });

  test('every pose solves to real numbers above the floor', () {
    final low = <String>{};
    for (final e in motions.entries) {
      for (var k = 0; k <= 10; k++) {
        final j = solvePose(e.value.at(k / 10, k / 10), female: k.isEven);
        for (final p in [...j.hand, ...j.elbow, ...j.foot, ...j.knee, j.head]) {
          expect(p.x.isFinite && p.y.isFinite && p.z.isFinite, isTrue, reason: e.key);
          if (p.y <= 0) low.add('${e.key} at $k: ${p.y}');
        }
        expect(buildScene(e.key, phase: k / 10, flip: true).solids, isNotEmpty);
      }
    }
    expect(low, isEmpty);
  });
}
