import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talim/data/store.dart';
import 'package:talim/data/user.dart';
import 'package:talim/main.dart';

import 'plan_test.dart' show person;

/// Set SHOTS to a folder to save a picture of each screen.
final _shots = Platform.environment['SHOTS'];

Future<void> shot(WidgetTester t, String name) async {
  expect(t.takeException(), isNull, reason: name);
  final dir = _shots;
  if (dir == null) return;
  final box = t.firstRenderObject<RenderRepaintBoundary>(find.byKey(const Key('shot')));
  await t.runAsync(() async {
    final image = await box.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<AppStore> launch(WidgetTester t, Size size, {UserProfile? user}) async {
  t.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  final store = AppStore(await SharedPreferences.getInstance());
  if (user != null) store.saveUser(user);
  await t.pumpWidget(RepaintBoundary(key: const Key('shot'), child: TalimApp(store: store)));
  await settle(t);
  return store;
}

/// Tooltips come from material_ui, which find.byTooltip does not know.
Finder icon(String label) => find.byWidgetPredicate((w) => w is Tooltip && w.message == label);

/// The figure never stops moving, so pumpAndSettle would not return.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> tap(WidgetTester t, String text) async {
  final f = find.text(text).last;
  await t.ensureVisible(f);
  await settle(t);
  await t.tap(f);
  await settle(t);
}

Future<void> choose(WidgetTester t, int menu, String option) async {
  await t.tap(find.byType(DropdownButton<int>).at(menu));
  await settle(t);
  final item = find.text(option);
  if (item.evaluate().isEmpty) {
    await t.scrollUntilVisible(item, 200, scrollable: find.byType(Scrollable).last);
  }
  await t.ensureVisible(item.last);
  await settle(t);
  await t.tap(item.last);
  await settle(t);
}

Future<void> loadFont() async {
  final font = FontLoader('Archivo')..addFont(rootBundle.load('assets/fonts/Archivo.ttf'));
  await font.load();
}

/// The two main journeys, run at one screen size in each test file.
void runFlows(String name, Size size) {
  setUpAll(loadFont);

  testWidgets('sign up and look around on $name', (t) async {
    final store = await launch(t, size);
    await shot(t, '$name-01-welcome');
    await tap(t, 'Get started');
    await tap(t, 'Continue');
    expect(find.text('Type your first name.'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Kavya');
    await tap(t, 'Female');
    await shot(t, '$name-02-name');
    await tap(t, 'Continue');
    await choose(t, 0, '1');
    await choose(t, 1, 'January');
    await choose(t, 2, '${DateTime.now().year - 28}');
    expect(find.text('28'), findsOneWidget);
    await shot(t, '$name-03-birth');
    await tap(t, 'Continue');
    await tap(t, 'Both');
    await shot(t, '$name-04-kind');
    await tap(t, 'Continue');
    await shot(t, '$name-05-body');
    await tap(t, 'Continue');
    await tap(t, 'Intermediate');
    await shot(t, '$name-06-level');
    await tap(t, 'See my plan');
    await shot(t, '$name-07-plan');
    expect(store.user, isNull);
    await tap(t, 'Start my plan');
    expect(store.user!.kind, Training.both);
    await tap(t, 'Mon');
    await shot(t, '$name-08-today');
    await t.tap(icon('Calendar'));
    await settle(t);
    await shot(t, '$name-09-calendar-empty');
    await t.tap(icon('Back to today'));
    await settle(t);
    await t.tap(icon('Your profile'));
    await settle(t);
    await shot(t, '$name-10-profile');
    await t.tap(icon('See full screen'));
    await settle(t);
    await shot(t, '$name-10b-full-screen');
    await t.tap(icon('Zoom in'));
    await tap(t, 'Reset');
    await t.tap(icon('Close full screen'));
    await settle(t);
    expect(find.text('Level'), findsOneWidget);
    await tap(t, 'Level');
    await tap(t, 'Pro');
    await shot(t, '$name-11-edit');
    await tap(t, 'Save');
    expect(store.user!.level, 2);
    await tap(t, 'Birth date');
    await shot(t, '$name-12-edit-date');
    await tap(t, 'Cancel');
    await tap(t, 'Delete my data');
    await tap(t, 'Delete');
    expect(store.user, isNull);
    expect(find.text('Get started'), findsOneWidget);
  });

  testWidgets('train a whole gym day on $name', (t) async {
    final store = await launch(t, size, user: person());
    final plan = store.plan[0];
    await tap(t, 'Mon');
    await tap(t, 'Start workout');
    await shot(t, '$name-20-warmup');
    await tap(t, 'Skip');
    await tap(t, 'Skip');
    expect(find.text(plan.work[0].move.name), findsWidgets);
    await t.tap(find.bySemanticsLabel('More weight'));
    await tap(t, 'Side');
    await shot(t, '$name-21-strength');
    await tap(t, 'Done, 10 reps');
    expect(find.text('Rest'), findsOneWidget);
    await tap(t, '+15 s');
    await shot(t, '$name-22-rest');
    await t.tap(icon('Leave workout'));
    await settle(t);
    await shot(t, '$name-23-resume');
    await tap(t, 'Carry on');
    expect(find.text('Set 2 of 3'), findsOneWidget);
    while (find.text('Finish workout').evaluate().isEmpty && find.text('Skip').evaluate().isNotEmpty) {
      await tap(t, 'Skip');
    }
    expect(find.text('Workout done'), findsOneWidget);
    await tap(t, 'Too easy');
    expect(find.text('Next Monday will be a little harder.'), findsOneWidget);
    await shot(t, '$name-24-done');
    await tap(t, 'Back to today');
    await t.tap(icon('Calendar'));
    await settle(t);
    expect(find.text('Bench press'), findsOneWidget);
    await shot(t, '$name-25-calendar');
    expect(store.session(store.now)!.volume, greaterThan(0));
  });
}
