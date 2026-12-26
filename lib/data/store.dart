import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'plan.dart';
import 'session.dart';
import 'user.dart';

/// Where someone stopped part way through today's plan.
typedef Progress = ({int weekday, int step, int set});

/// Profile, plan and history. Everything stays on this device.
class AppStore extends ChangeNotifier {
  AppStore(this._prefs, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now {
    _load();
  }

  static Future<AppStore> open() async => AppStore(await SharedPreferences.getInstance());

  static const _userKey = 'user', _logKey = 'sessions', _weightKey = 'weights', _progressKey = 'progress', _sinceKey = 'since';

  final SharedPreferences _prefs;
  final DateTime Function() _clock;
  UserProfile? _user;
  final Map<String, Session> _sessions = {};
  final Map<String, int> _weights = {};

  UserProfile? get user => _user;
  DateTime get now => _clock();
  int get today => now.weekday - 1;

  static String dayKey(DateTime d) =>
      '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';

  void _load() {
    T? read<T>(String key, T Function(dynamic json) parse) {
      final raw = _prefs.getString(key);
      if (raw == null) return null;
      try {
        return parse(jsonDecode(raw));
      } catch (e) {
        // A damaged entry should not stop the app from opening.
        debugPrint('Could not read $key: $e');
        return null;
      }
    }

    final saved = read(_userKey, (j) => UserProfile.fromJson(j as Map<String, dynamic>));
    if (saved != null && saved.age >= 10) _user = saved;
    _sessions.addAll(read(_logKey, (j) => {
          for (final e in (j as Map<String, dynamic>).entries) e.key: Session.fromJson(e.value as Map<String, dynamic>)
        }) ?? {});
    _weights.addAll(read(_weightKey, (j) => (j as Map<String, dynamic>).cast<String, int>()) ?? {});
  }

  // --------------------------------------------------------------- profile

  void saveUser(UserProfile next) {
    final old = _user;
    if (!_prefs.containsKey(_sinceKey)) _prefs.setString(_sinceKey, dayKey(now));
    _user = next;
    _prefs.setString(_userKey, jsonEncode(next.toJson()));
    final samePlan = old != null && old.kg == next.kg && old.level == next.level && old.gender == next.gender && old.born == next.born;
    if (!samePlan) {
      // Old weights may be wrong for the new details.
      _weights.clear();
      _prefs.remove(_weightKey);
    }
    if (!samePlan || old.kind != next.kind) _prefs.remove(_progressKey);
    notifyListeners();
  }

  /// Removes everything saved about the person.
  void deleteAll() {
    _user = null;
    _sessions.clear();
    _weights.clear();
    for (final k in [_userKey, _logKey, _weightKey, _progressKey, _sinceKey]) {
      _prefs.remove(k);
    }
    notifyListeners();
  }

  // ------------------------------------------------------------------ plan

  /// This week, adjusted by how earlier sessions felt and the weights used.
  List<DayPlan> get plan {
    final u = _user!, todayKey = dayKey(now);
    final base = makePlan(u);
    return [
      for (final d in base)
        tuneDay(
          d,
          _sessions.entries
              .where((e) => e.key.compareTo(todayKey) < 0 && e.value.finished && e.value.weekday == d.weekday && e.value.focus == d.focus)
              .fold(0, (t, e) => t + 1 - e.value.mood)
              .clamp(-3, 4),
          _weights,
        )
    ];
  }

  List<DateTime> get weekDates {
    final n = now;
    return [for (var i = 0; i < 7; i++) DateTime(n.year, n.month, n.day - today + i)];
  }

  void setWeight(String id, int kg) {
    _weights[id] = kg;
    _prefs.setString(_weightKey, jsonEncode(_weights));
  }

  // --------------------------------------------------------------- history

  /// Whether [d] came before the plan was made, so nothing was missed then.
  bool isBeforeStart(DateTime d) => dayKey(d).compareTo(_prefs.getString(_sinceKey) ?? dayKey(now)) < 0;

  Session? session(DateTime d) => _sessions[dayKey(d)];

  DateTime? get firstDay => _sessions.isEmpty ? null : DateTime.parse(_sessions.keys.reduce((a, b) => a.compareTo(b) < 0 ? a : b));

  DateTime get lastDone => _sessions.isEmpty ? now : DateTime.parse(_sessions.keys.reduce((a, b) => a.compareTo(b) > 0 ? a : b));

  /// Adds one finished set to today.
  void record(DayPlan day, PlanStep step, {int? kg}) {
    final x = step.item;
    final s = _sessions.putIfAbsent(dayKey(now), () => Session(weekday: day.weekday, focus: day.focus, yoga: day.yoga));
    if (s.weekday != day.weekday) {
      s
        ..weekday = day.weekday
        ..finished = false
        ..yoga = s.yoga && day.yoga
        ..focus = day.focus;
    }
    var log = s.items.where((e) => e.id == x.id && (e.sets.first.secs == null) == (x.secs == null)).firstOrNull;
    if (log == null) s.items.add(log = ExerciseLog(x.id, side: x.side));
    log.sets.add((reps: x.reps, secs: x.secs, kg: x.kg == null ? null : kg ?? x.kg));
    log.seconds += x.workSeconds + (x.secs != null && x.sets == 1 ? 0 : step.rest);
    _saveSessions();
  }

  void finishToday() {
    session(now)?.finished = true;
    _prefs.remove(_progressKey);
    _saveSessions();
  }

  void setMood(int mood) {
    session(now)?.mood = mood;
    _saveSessions();
  }

  void _saveSessions() {
    _prefs.setString(_logKey, jsonEncode({for (final e in _sessions.entries) e.key: e.value.toJson()}));
    notifyListeners();
  }

  // -------------------------------------------------------------- progress

  /// Where to pick up [weekday]'s plan, if it was started earlier today.
  Progress? progressFor(int weekday) {
    final v = _prefs.getStringList(_progressKey);
    if (v == null || v.length != 4 || v[0] != dayKey(now) || v[1] != '$weekday') return null;
    final step = int.tryParse(v[2]), set = int.tryParse(v[3]);
    if (step == null || set == null) return null;
    final steps = plan[weekday].steps;
    if (step >= steps.length || set > steps[step].item.sets) return null;
    return (weekday: weekday, step: step, set: set);
  }

  void saveProgress(int weekday, int step, int set) =>
      _prefs.setStringList(_progressKey, [dayKey(now), '$weekday', '$step', '$set']);
}

/// Hands the store to the screens.
class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child}) : super(notifier: store);

  static AppStore of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
  static AppStore read(BuildContext context) => context.getInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}
