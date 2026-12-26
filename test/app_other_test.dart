import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talim/data/user.dart';

import 'app_flow.dart';
import 'plan_test.dart' show person;

void main() {
  setUpAll(loadFont);

  testWidgets('yoga timers run and switch sides by themselves', (t) async {
    await launch(t, const Size(390, 844), user: person(kind: Training.yoga));
    await tap(t, 'Wed');
    await shot(t, 'phone-30-yoga-day');
    await tap(t, 'Start yoga');
    for (var i = 0; i < 3; i++) {
      await tap(t, 'Skip');
    }
    expect(find.text('Left side'), findsOneWidget);
    await tap(t, 'Start timer');
    expect(find.text('Pause'), findsOneWidget);
    await shot(t, 'phone-31-tree');
    expect(t.takeException(), isNull);
  });

  testWidgets('under 18 needs a parent, under 10 is turned away', (t) async {
    final store = await launch(t, const Size(390, 844)), year = DateTime.now().year;
    await tap(t, 'Get started');
    await t.enterText(find.byType(TextField), 'Meera');
    await tap(t, 'Female');
    await tap(t, 'Continue');
    await choose(t, 0, '1');
    await choose(t, 1, 'January');
    await choose(t, 2, '${year - 8}');
    await tap(t, 'Continue');
    expect(find.text('See you when you’re 10'), findsOneWidget);
    await shot(t, 'phone-40-young');
    await tap(t, 'Change birth date');
    await choose(t, 2, '${year - 12}');
    await tap(t, 'Continue');
    await shot(t, 'phone-41-parent');
    await tap(t, 'My parent is here');
    await choose(t, 0, '${year - 15}');
    await tap(t, 'I’m their parent, and I say yes');
    expect(find.text('A parent or guardian has to be an adult.'), findsOneWidget);
    await shot(t, 'phone-42-consent');
    await choose(t, 0, '${year - 40}');
    await tap(t, 'I’m their parent, and I say yes');
    expect(find.text('Gym, yoga or both?'), findsOneWidget);
    expect(store.user, isNull);
  });

  testWidgets('large text does not break the layout', (t) async {
    await launch(t, const Size(390, 844), user: person());
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await settle(t);
    await shot(t, 'phone-50-large-text');
    await tap(t, 'Start workout');
    await shot(t, 'phone-51-large-text-workout');
  });
}
