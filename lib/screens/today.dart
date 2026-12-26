import 'package:material_ui/material_ui.dart';

import '../data/moves.dart';
import '../data/plan.dart';
import '../data/store.dart';
import '../data/user.dart';
import '../figure/figure_stage.dart';
import '../ui.dart';
import 'calendar.dart';
import 'profile.dart';
import 'workout.dart';

/// The home screen: this week, and everything in the chosen day.
class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> with WidgetsBindingObserver {
  late int _day;
  late String _date;
  String? _show;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reset();
  }

  void _reset() {
    final store = StoreScope.read(context);
    _day = store.today;
    _date = AppStore.dayKey(store.now);
    _show = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Left open overnight: move on to the new day.
    if (state == AppLifecycleState.resumed && _date != AppStore.dayKey(StoreScope.read(context).now)) setState(_reset);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(page<void>(screen));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), user = store.user;
    if (user == null) return const Scaffold();
    final week = store.plan, plan = week[_day], dates = store.weekDates, today = store.today;
    final ids = {for (final s in plan.steps) s.item.id};
    final show = ids.contains(_show) ? _show! : plan.hero;
    final log = store.session(dates[_day]);
    final isToday = _day == today, resume = store.progressFor(_day) != null;
    final canStart = log == null || isToday || resume;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(child: Text('${isToday ? 'Today, ' : ''}${longDate(dates[_day])}', style: type(14, color: C.grey))),
                  IconTap(Glyph.calendar, label: 'Calendar', stroke: 1.8, color: C.white, onTap: () => _open(const CalendarScreen())),
                  IconTap(Glyph.person, label: 'Your profile', stroke: 1.8, color: C.white, onTap: () => _open(const ProfileScreen())),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Semantics(
                header: true,
                child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(plan.focus, style: heading(32))),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(spacing: 4, children: [for (var i = 0; i < 7; i++) Expanded(child: _dayButton(store, week[i], dates[i], today))]),
            ),
            SizedBox(
              height: stageHeight(context, 290),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: FigureStage(
                      id: show,
                      label: '3D figure showing ${moves[show]!.name}. Drag to turn it.',
                      female: user.gender == Gender.female,
                      barefoot: plan.yoga,
                    ),
                  ),
                  Positioned(left: 20, bottom: 10, child: IgnorePointer(child: Text(moves[show]!.name, style: type(14, weight: 600, color: C.ink)))),
                ],
              ),
            ),
            Expanded(
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: const BoxDecoration(color: C.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  children: [for (final p in plan.phases) ..._phase(p, show)],
                ),
              ),
            ),
            Container(
              decoration: const BoxDecoration(color: C.white, border: Border(top: BorderSide(color: C.line))),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  child: Row(
                    spacing: 8,
                    children: [
                      if (log != null)
                        Expanded(
                          child: PillButton('See what you did', light: resume, trailing: canStart ? null : '${log.minutes} min', onTap: () => _open(CalendarScreen(day: dates[_day]))),
                        ),
                      if (canStart)
                        Expanded(
                          flex: log == null || resume ? 1 : 0,
                          child: SizedBox(
                            width: log == null || resume ? null : 104,
                            child: PillButton(
                              resume ? 'Carry on' : log != null ? 'Again' : plan.yoga ? 'Start yoga' : 'Start workout',
                              light: log != null && !resume,
                              trailing: log == null && !resume ? '${plan.minutes} min' : null,
                              onTap: () => _open(WorkoutScreen(weekday: _day)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dayButton(AppStore store, DayPlan d, DateTime date, int today) {
    final i = d.weekday, on = i == _day, done = store.session(date) != null;
    final missed = !done && i < today && !store.isBeforeStart(date);
    return Tap(
      onTap: () => setState(() {
        _day = i;
        _show = null;
      }),
      selected: on,
      radius: 16,
      color: on ? C.ink : Colors.transparent,
      label: '${d.day}, ${d.focus}${done ? ', done' : missed ? ', not done' : ''}',
      child: SizedBox(
        height: 60,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(d.day.substring(0, 3), textScaler: TextScaler.noScaling, style: type(12, color: on ? C.white : C.ink)),
            Text('${date.day}', textScaler: TextScaler.noScaling, style: type(17, weight: 700, line: 22, color: on ? C.white : C.ink)),
            SizedBox(
              height: 12,
              child: Center(
                child: done
                    ? GlyphIcon(Glyph.check, size: 12, stroke: 4, color: on ? const Color(0xFFFF7A52) : C.hotText)
                    : missed
                        ? Container(width: 8, height: 2, color: on ? C.onInk : const Color(0xFF7A848D))
                        : i == today
                            ? Container(width: 6, height: 6, decoration: const BoxDecoration(color: C.hot, shape: BoxShape.circle))
                            : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _phase(Phase p, String show) => [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Semantics(header: true, child: Text(p.name, style: type(17, weight: 700, width: 112, color: C.ink))),
            Text('${p.minutes} min', style: type(14, color: C.grey)),
          ],
        ),
        const SizedBox(height: 4),
        for (final x in p.items)
          Tap(
            onTap: () => setState(() => _show = x.id),
            selected: show == x.id,
            radius: 0,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
              child: Row(
                spacing: 12,
                children: [
                  Expanded(child: Text(x.move.name, style: type(16, weight: show == x.id ? 700 : 500, color: show == x.id ? C.hotText : C.ink))),
                  Text(x.dose, style: type(14, color: C.grey, tabular: true)),
                ],
              ),
            ),
          ),
        const SizedBox(height: 20),
      ];
}
