import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:talim/data/moves.dart';
import 'package:talim/data/plan.dart';
import 'package:talim/data/user.dart';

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

/// Every movement the 3D engine can show.
final engine = File('assets/talim-3d/talim-3d.js').readAsStringSync();
final motions = {
  for (final m in RegExp(r'^(\w+):\{', multiLine: true).allMatches(engine)) m[1]!,
};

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
      if (u.age >= 65) expect(ids.intersection({'jacks', 'pushup', 'plank', 'boat', 'dog', 'cobra', 'crunch'}), isEmpty);
    }
  });

  test('both mixes gym and yoga days', () {
    for (final u in everyone().where((u) => u.kind == Training.both)) {
      final plan = makePlan(u);
      expect(plan.where((d) => d.yoga && !d.isRest), isNotEmpty);
      expect(plan.where((d) => !d.yoga && !d.isRest), isNotEmpty);
    }
  });

  test('yoga follows the design for age and level', () {
    List<String> ids(List<Item> l) => [for (final x in l) x.id];
    final adult = makePlan(person(kind: Training.yoga));
    expect(adult.map((d) => d.focus), ['Strong and steady', 'Balance', 'Open hips and back', 'Slow stretch', 'Strong and steady', 'Slow stretch', 'Rest and breathe']);
    expect(ids(adult[1].work), ['mountain', 'tree', 'warrior2', 'triangle', 'dog']);
    expect(adult[1].work.map((x) => x.dose), ['3 × 30 s', '3 × 30 s each side', '3 × 30 s each side', '3 × 30 s each side', '3 × 30 s']);
    expect(adult[1].phases.map((p) => p.name), ['Settle in', 'Poses', 'Relax']);
    expect(makePlan(person(age: 11, kind: Training.yoga))[0].focus, 'Animal yoga');
    // Nothing on the floor for seniors.
    final floor = {'seat', 'catcow', 'twist', 'child', 'savasana', 'dog', 'cobra', 'boat', 'plank', 'bridge'};
    for (var level = 0; level < 3; level++) {
      for (final d in makePlan(person(age: 70, level: level, kind: Training.yoga))) {
        expect({for (final s in d.steps) s.item.id}.intersection(floor), isEmpty);
      }
    }
  });

  test('both rests with yoga on Sunday', () {
    final sunday = makePlan(person(kind: Training.both))[6];
    expect(sunday.yoga && sunday.isRest, isTrue);
  });

  test('starting weights use steps the equipment has', () {
    expect(startingWeight(person(), 'bench'), 22.5);
    expect(startingWeight(person(kg: null), 'bench'), 20);
    expect(startingWeight(person(), 'squat'), isNull);
    for (final u in everyone()) {
      for (final id in moves.keys) {
        final kg = startingWeight(u, id);
        if (kg != null) expect(kg % weightStep(id), 0, reason: '$id for ${u.kg} kg');
      }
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

  test('the app and the 3D engine know the same exercises and muscles', () {
    final coached = {for (final m in RegExp(r"^(\w+):mv\('[^']", multiLine: true).allMatches(engine)) m[1]!};
    expect(moves.keys.toSet(), coached);
    expect(motions, containsAll({...moves.keys, 'idle', 'measure'}));
    final muscles = RegExp("const MUS=\\[(.*?)\\]").firstMatch(engine)![1]!;
    for (final m in moves.values) {
      for (final x in m.muscles) {
        expect(muscles, contains("'$x'"));
      }
    }
  });
}
