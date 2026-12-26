import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../data/user.dart';
import '../figure/figure_stage.dart';
import '../ui.dart';

class DoneScreen extends StatelessWidget {
  const DoneScreen({super.key, required this.weekday});
  final int weekday;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), log = store.session(store.now), user = store.user;
    if (log == null || user == null) return const Scaffold();
    final week = store.plan, plan = week[weekday], next = week[(store.today + 1) % 7];
    // Cardio and rest days have nothing to make harder or lighter.
    final canTune = plan.work.any((x) => (x.secs ?? 0) <= 120);

    Widget stat(int value, String unit) => Expanded(
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text('$value', style: type(34, weight: 750, width: 118, line: 40, color: C.ink)), Text(value == 1 ? unit.substring(0, unit.length - 1) : unit, style: type(14, color: C.grey))],
            ),
          ),
        );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(header: true, child: Text(plan.yoga ? 'Yoga done' : 'Workout done', style: heading(34))),
                  const SizedBox(height: 4),
                  Text('${plan.day}, ${plan.focus.toLowerCase()}', style: type(16, color: C.grey)),
                ],
              ),
            ),
            SizedBox(
              height: stageHeight(context, 344),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: FigureStage(
                      id: 'idle',
                      label: '3D figure with the muscles you trained today in orange. Drag to turn it.',
                      female: user.gender == Gender.female,
                      barefoot: plan.yoga,
                      muscles: log.muscles,
                    ),
                  ),
                  if (log.muscles.isNotEmpty)
                    Positioned(
                      left: 20,
                      bottom: 12,
                      child: Row(
                        spacing: 7,
                        children: [Container(width: 9, height: 9, decoration: const BoxDecoration(color: C.hot, shape: BoxShape.circle)), Text('Trained today', style: type(14, color: C.grey))],
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Sheet(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
                bottom: PillButton('Back to today', onTap: () => Navigator.of(context).pop()),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [stat(log.items.length, plan.yoga ? 'poses' : 'exercises'), stat(log.sets, plan.yoga ? 'holds' : 'sets'), stat(log.minutes, 'minutes')]),
                    if (canTune) ...[
                      const SizedBox(height: 18),
                      Text('How did it feel?', style: type(17, weight: 700, color: C.ink)),
                      const SizedBox(height: 10),
                      Row(
                        spacing: 8,
                        children: [
                          for (final (i, name) in const ['Too easy', 'Just right', 'Too hard'].indexed)
                            Expanded(child: ChoicePill(name, height: 48, size: 15, on: log.mood == i, onTap: () => store.setMood(i))),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Semantics(
                        liveRegion: true,
                        child: Text('Next ${plan.day} ${const ['will be a little harder.', 'stays the same.', 'will be a little lighter.'][log.mood]}', style: type(14, line: 20, color: C.grey)),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text.rich(TextSpan(children: [TextSpan(text: 'Tomorrow ', style: type(15, weight: 700)), TextSpan(text: next.focus)]), style: type(15, color: C.ink)),
                        ),
                        Text('${next.minutes} min', style: type(15, color: C.grey)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
