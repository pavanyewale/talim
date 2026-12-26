import 'package:material_ui/material_ui.dart';

import '../data/session.dart';
import '../data/store.dart';
import '../ui.dart';

/// Month view of every session, with the details of the chosen day.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, this.day});
  final DateTime? day;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _pick = widget.day ?? StoreScope.read(context).lastDone;
  late DateTime _month = DateTime(_pick.year, _pick.month);

  static int _index(DateTime d) => d.year * 12 + d.month;
  static String _hours(int m) => m < 60 ? '$m min' : '${m ~/ 60} h${m % 60 == 0 ? '' : ' ${m % 60} min'}';

  void _move(int by) => setState(() => _month = DateTime(_month.year, _month.month + by));

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), now = store.now;
    if (store.user == null) return const Scaffold();
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final logs = [for (var i = 1; i <= days; i++) store.session(DateTime(_month.year, _month.month, i))];
    final did = logs.nonNulls.toList(), minutes = did.fold(0, (t, s) => t + s.minutes);
    final canPrev = _index(_month) > _index(store.firstDay ?? now), canNext = _index(_month) <= _index(now);
    final title = '${monthNames[_month.month - 1]} ${_month.year}';
    final summary = did.isNotEmpty
        ? '${did.length} ${did.length == 1 ? 'day' : 'days'}, ${_hours(minutes)}'
        : _index(_month) > _index(now)
            ? 'Coming up'
            : 'No exercise yet';

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: Row(
                children: [
                  IconTap(Glyph.back, label: 'Back to today', onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(header: true, child: FittedBox(fit: BoxFit.scaleDown, child: Text(title, style: heading(24)))),
                        Semantics(liveRegion: true, child: Text(summary, style: type(14, line: 18, color: C.grey))),
                      ],
                    ),
                  ),
                  IconTap(Glyph.left, label: 'Previous month', size: 20, stroke: 2.6, width: 44, onTap: canPrev ? () => _move(-1) : null),
                  IconTap(Glyph.right, label: 'Next month', size: 20, stroke: 2.6, width: 44, onTap: canNext ? () => _move(1) : null),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
              child: Column(
                children: [
                  ExcludeSemantics(
                    child: Row(children: [for (final h in const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']) Expanded(child: Text(h, textAlign: TextAlign.center, style: type(13, color: C.grey)))]),
                  ),
                  const SizedBox(height: 4),
                  _grid(store, days, logs),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 8, 6, 14),
                    child: Row(
                      spacing: 18,
                      children: [
                        if (did.any((s) => !s.yoga)) _legend('Gym', C.ink),
                        if (did.any((s) => s.yoga)) _legend('Yoga', C.yoga),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _details(store)),
          ],
        ),
      ),
    );
  }

  Widget _legend(String text, Color color) => Row(
        spacing: 6,
        children: [Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)), Text(text, style: type(13, color: C.grey))],
      );

  Widget _grid(AppStore store, int days, List<Session?> logs) {
    final lead = _month.weekday - 1, rows = ((lead + days) / 7).ceil();
    final height = stageHeight(context, 46).clamp(38.0, 50.0);
    return Column(
      children: [
        for (var r = 0; r < rows; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: SizedBox(
                    height: height,
                    child: switch (r * 7 + c - lead + 1) {
                      final d when d >= 1 && d <= days => _cell(store, DateTime(_month.year, _month.month, d), logs[d - 1], height - 2),
                      _ => null,
                    },
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _cell(AppStore store, DateTime d, Session? log, double size) {
    final key = AppStore.dayKey(d), today = AppStore.dayKey(store.now), on = key == AppStore.dayKey(_pick);
    final color = log != null
        ? C.white
        : key == today
            ? const Color(0xFFB8300A)
            : key.compareTo(today) > 0
                ? const Color(0xFF5D666F)
                : C.ink;
    return Center(
      child: Tap(
        onTap: () => setState(() => _pick = d),
        selected: on,
        radius: size / 2,
        border: BorderSide(width: 2, color: on ? const Color(0xFFD93E12) : Colors.transparent),
        label: '${longDate(d)}${key == today ? ', today' : ''}${log == null ? '' : ', ${log.focus}, ${log.minutes} minutes'}',
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: Container(
              width: size - 10,
              height: size - 10,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: log == null ? null : log.yoga ? C.yoga : C.ink),
              child: Text('${d.day}', textScaler: TextScaler.noScaling, style: type(16, weight: log != null || key == today ? 750 : 450, color: color, tabular: true)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _details(AppStore store) {
    final log = store.session(_pick), plan = store.plan[_pick.weekday - 1];
    final key = AppStore.dayKey(_pick), today = AppStore.dayKey(store.now), order = key.compareTo(today);
    final before = store.isBeforeStart(_pick);
    final empty = order > 0
        ? 'Planned, about ${plan.minutes} minutes.'
        : order == 0
            ? 'Not done yet. About ${plan.minutes} minutes.'
            : before
                ? 'This was before you started your plan.'
                : plan.isRest
                    ? 'This was a rest day.'
                    : 'Nothing was recorded on this day.';
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(color: C.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      child: ListView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.paddingOf(context).bottom),
        children: [
          Text('${order == 0 ? 'Today, ' : ''}${longDate(_pick)}', style: type(14, color: C.grey)),
          const SizedBox(height: 2),
          Semantics(header: true, child: Text(log?.focus ?? (order >= 0 ? plan.focus : 'No exercise'), style: heading(24))),
          if (log == null)
            Padding(padding: const EdgeInsets.only(top: 8), child: Text(empty, style: type(16, line: 23, color: C.grey)))
          else ...[
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 16,
              runSpacing: 8,
              children: [
                for (final (value, unit) in [
                  (log.minutes, 'minutes'),
                  if (log.yoga) (log.items.length, 'poses'),
                  (log.sets, log.yoga ? 'holds' : 'sets'),
                  if (log.reps > 0) (log.reps, 'reps'),
                  if (log.volume > 0) (log.volume, 'kg lifted'),
                ])
                  MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [Text(_thousands(value), style: type(26, weight: 750, width: 114, line: 31, color: C.ink, tabular: true)), Text(value == 1 && unit.endsWith('s') ? unit.substring(0, unit.length - 1) : unit, style: type(13, color: C.grey))],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1, color: C.line),
            for (final x in log.items) _row(x, log.yoga),
          ],
        ],
      ),
    );
  }

  static String _thousands(int n) => '$n'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');

  Widget _row(ExerciseLog x, bool yoga) {
    final detail = x.detail(yoga: yoga);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(x.name, style: type(16, weight: 650, color: C.ink))),
              Text('${x.minutes} min', style: type(14, color: C.grey, tabular: true)),
            ],
          ),
          if (detail.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(detail, style: type(14, line: 19, color: C.grey, tabular: true))),
        ],
      ),
    );
  }
}
