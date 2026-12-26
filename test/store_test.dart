import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talim/data/plan.dart';
import 'package:talim/data/store.dart';
import 'package:talim/data/user.dart';

import 'plan_test.dart' show person;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  // A Monday.
  var now = DateTime(2026, 12, 21, 9);
  AppStore open() => AppStore(prefs, clock: () => now);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    now = DateTime(2026, 12, 21, 9);
  });

  test('profile, sets and weights survive a restart', () {
    final store = open()..saveUser(person());
    final day = store.plan[0], step = day.steps.firstWhere((s) => s.item.id == 'bench');
    store
      ..record(day, step, kg: 25)
      ..record(day, step, kg: 30)
      ..setWeight('bench', 30)
      ..saveProgress(0, 3, 2);
    final again = open(), log = again.session(now)!;
    expect(again.user!.name, 'Kavya');
    expect(log.sets, 2);
    expect(log.volume, 10 * 55);
    expect(log.items.single.detail(yoga: false), '2 sets: 10, 10 reps at 25 to 30 kg');
    expect(again.plan[0].work[0].kg, 30);
    expect(again.progressFor(0), (weekday: 0, step: 3, set: 2));
    again.finishToday();
    expect(again.progressFor(0), isNull);
  });

  test('half kilos survive a restart, and dumbbells count for both hands', () {
    final store = open()..saveUser(person());
    final day = store.plan[0];
    PlanStep step(String id) => day.steps.firstWhere((s) => s.item.id == id);
    store
      ..record(day, step('bench'), kg: 22.5)
      ..record(day, step('press'), kg: 5)
      ..setWeight('bench', 27.5);
    final again = open(), log = again.session(now)!;
    expect(log.items.first.detail(yoga: false), '1 set: 10 reps at 22.5 kg');
    expect(log.volume, 225 + 10 * 5 * 2);
    expect(again.plan[0].work[0].kg, 27.5);
  });

  test('how it felt changes the same day next week, not today', () {
    final store = open()..saveUser(person());
    final day = store.plan[0];
    store
      ..record(day, day.steps.last)
      ..finishToday()
      ..setMood(0);
    expect(store.plan[0].work[0].reps, 10);
    now = DateTime(2026, 12, 28, 9);
    expect(store.plan[0].work[0].reps, 11);
    expect(store.plan[1].work[0].reps, 10);
  });

  test('progress does not carry over to the next day', () {
    final store = open()
      ..saveUser(person())
      ..saveProgress(0, 2, 1);
    now = now.add(const Duration(days: 1));
    expect(store.progressFor(0), isNull);
  });

  test('new body details reset chosen weights, a new name does not', () {
    final store = open()
      ..saveUser(person())
      ..setWeight('bench', 60)
      ..saveUser(person().copyWith(name: 'Asha'));
    expect(store.plan[0].work[0].kg, 60);
    store.saveUser(store.user!.copyWith(kg: 50));
    expect(store.plan[0].work[0].kg, isNot(60));
  });

  test('delete removes everything, and damaged data does not crash', () async {
    open()
      ..saveUser(person(kind: Training.both))
      ..deleteAll();
    expect(prefs.getKeys(), isEmpty);
    await prefs.setString('user', '{broken');
    await prefs.setString('sessions', '[]');
    expect(open().user, isNull);
  });
}
