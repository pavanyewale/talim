import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/moves.dart';
import '../data/plan.dart';
import '../data/store.dart';
import '../data/user.dart';
import '../figure/figure_stage.dart';
import '../ui.dart';

enum _Page { welcome, name, birth, young, parent, consent, kind, body, level, plan }

/// Welcome to finished plan. Nothing is saved until "Start my plan".
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _tour = ['bsquat', 'warrior2', 'row', 'tree', 'press'];

  var _page = _Page.welcome;
  final _name = TextEditingController();
  Gender? _gender;
  int? _d, _m, _y, _parentYear;
  int _cm = 170, _kg = 70, _level = 0, _turn = 0;
  bool _noKg = false, _feet = false;
  Training _kind = Training.gym;
  String _error = '', _sizedFor = '';
  late final Timer _cycle;

  @override
  void initState() {
    super.initState();
    _cycle = Timer.periodic(const Duration(milliseconds: 7600), (_) {
      final moving = _page == _Page.welcome || (_page == _Page.kind && _kind == Training.both);
      if (moving && !MediaQuery.disableAnimationsOf(context)) setState(() => _turn++);
    });
  }

  @override
  void dispose() {
    _cycle.cancel();
    _name.dispose();
    super.dispose();
  }

  DateTime? get _born => validBirthDate(_d, _m, _y);
  int? get _age {
    final b = _born;
    return b == null ? null : ageOn(b, DateTime.now());
  }

  bool get _minor => (_age ?? 18) < 18;

  UserProfile get _user => UserProfile(name: _name.text.trim(), gender: _gender!, born: _born!, cm: _cm, kg: _noKg ? null : _kg, level: _level, kind: _kind);

  void _go(_Page p) => setState(() {
        _page = p;
        _error = '';
        _turn = 0;
      });

  void _fail(String text) => setState(() => _error = text);

  void _next() {
    FocusScope.of(context).unfocus();
    switch (_page) {
      case _Page.welcome:
        _go(_Page.name);
      case _Page.name:
        if (_name.text.trim().isEmpty) return _fail('Type your first name.');
        if (_gender == null) return _fail('Choose one of the gender options.');
        _go(_Page.birth);
      case _Page.birth:
        final age = _age;
        if (age == null) {
          return _fail(_d != null && _m != null && _y != null ? 'That date doesn’t exist yet. Check the day, month and year.' : 'Pick your day, month and year.');
        }
        if (age < 10) return _go(_Page.young);
        // Start the sliders near a likely size, once for each age and gender.
        final key = '$age$_gender', woman = _gender == Gender.female;
        if (_sizedFor != key) {
          _sizedFor = key;
          _cm = age < 13 ? 145 : age < 16 ? 158 : woman ? 160 : 170;
          _kg = age < 13 ? 38 : age < 16 ? 50 : woman ? 60 : 70;
        }
        _go(age < 18 ? _Page.parent : _Page.kind);
      case _Page.parent:
        _parentYear = null;
        _go(_Page.consent);
      case _Page.consent:
        final y = _parentYear;
        if (y == null) return _fail('Pick the year you were born.');
        // Whole years only, so someone turning 18 this year has to wait.
        if (DateTime.now().year - y <= 18) return _fail('A parent or guardian has to be an adult.');
        _go(_Page.kind);
      case _Page.kind:
        _go(_Page.body);
      case _Page.body:
        _go(_Page.level);
      case _Page.level:
        _go(_Page.plan);
      case _Page.plan:
        final store = StoreScope.read(context);
        Navigator.of(context).popUntil((r) => r.isFirst);
        store.saveUser(_user);
      case _Page.young:
        break;
    }
  }

  void _back() => _go(switch (_page) {
        _Page.welcome || _Page.name => _Page.welcome,
        _Page.birth => _Page.name,
        _Page.young || _Page.parent => _Page.birth,
        _Page.consent => _Page.parent,
        _Page.kind => _minor ? _Page.parent : _Page.birth,
        _Page.body => _Page.kind,
        _Page.level => _Page.body,
        _Page.plan => _Page.level,
      });

  String get _figure {
    final age = _age ?? 30, kid = age < 13, old = age >= 65;
    switch (_page) {
      case _Page.name:
        return 'idle';
      case _Page.body:
        return 'measure';
      case _Page.young:
        return 'jacks';
      case _Page.kind:
        final yoga = _kind == Training.yoga || (_kind == Training.both && _turn.isEven);
        if (yoga) return old ? 'chairtwist' : 'tree';
        return kid ? 'pushup' : old ? 'row' : age < 18 ? 'squat' : 'bsquat';
      case _Page.level:
        if (_kind == Training.yoga) return (old ? ['chairarms', 'chairtwist', 'warrior1'] : ['mountain', 'warrior2', 'boat'])[_level];
        return (kid
            ? ['squat', 'pushup', 'plank']
            : age < 18
                ? ['squat', 'lunge', 'legpress']
                : old
                    ? ['sitstand', 'row', 'legpress']
                    : ['squat', 'row', 'bsquat'])[_level];
      default:
        return _tour[_turn % _tour.length];
    }
  }

  Widget _stage(double height, String label) => SizedBox(
        height: stageHeight(context, height),
        child: FigureStage(
          id: _figure,
          label: label,
          female: _gender == Gender.female,
          barefoot: moves[_figure]?.isYoga ?? false,
          tall: _cm.toDouble(),
        ),
      );

  Widget _title(String text) => Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 0), child: Semantics(header: true, child: Text(text, style: heading(28))));

  Widget _errorText() => Semantics(liveRegion: true, child: Text(_error, style: type(15, weight: 600, line: 21, color: C.error)));

  Widget _intro(String title, String text) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(title, style: heading(32))),
          const SizedBox(height: 8),
          Text(text, style: type(16, line: 23, color: C.grey)),
        ],
      );

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _page == _Page.welcome,
        onPopInvokedWithResult: (didPop, _) => didPop ? null : _back(),
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_page != _Page.welcome && _page != _Page.young) _progress(),
                ...switch (_page) {
                  _Page.welcome => _welcome(),
                  _Page.name => _namePage(),
                  _Page.birth => _birthPage(),
                  _Page.young => _youngPage(),
                  _Page.parent => _parentPage(),
                  _Page.consent => _consentPage(),
                  _Page.kind => _kindPage(),
                  _Page.body => _bodyPage(),
                  _Page.level => _levelPage(),
                  _Page.plan => _planPage(),
                },
              ],
            ),
          ),
        ),
      );

  Widget _progress() {
    final at = switch (_page) {
      _Page.name => 1,
      _Page.birth || _Page.parent || _Page.consent => 2,
      _Page.kind => 3,
      _Page.body => 4,
      _ => 5,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Row(
        children: [
          IconTap(Glyph.back, label: 'Back', onTap: _back),
          Expanded(
            child: Semantics(
              label: 'Step $at of 5',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Row(
                  spacing: 5,
                  children: [
                    for (var k = 1; k <= 5; k++)
                      Expanded(child: Container(height: 5, decoration: BoxDecoration(color: k <= at ? C.ink : C.track, borderRadius: BorderRadius.circular(3)))),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  List<Widget> _welcome() {
    final saved = StoreScope.of(context).user;
    return [
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [const TalimMark(), const SizedBox(width: 10), Text('talim', style: type(34, weight: 750, width: 122, spacing: -1.1, color: C.ink))],
        ),
      ),
      _stage(430, '3D figure showing gym and yoga exercises. Drag to turn it.'),
      Expanded(
        child: Sheet(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 8),
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PillButton('Get started', onTap: _next),
              if (saved != null)
                Tap(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: SizedBox(height: 48, child: Center(child: Text('Continue as ${saved.name}', style: type(16, weight: 600, color: C.ink)))),
                ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(header: true, child: Text('Your trainer, every day', style: heading(34))),
              const SizedBox(height: 10),
              Text('A seven-day gym or yoga plan, made for your age, body and level.', style: type(17, line: 25, color: C.grey)),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _namePage() {
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    return [
      _title('Tell us about you'),
      if (!typing) _stage(290, '3D guide. It changes to match the gender you choose.') else const SizedBox(height: 12),
      Expanded(
        child: Sheet(
          bottom: PillButton('Continue', onTap: _next),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NameField(controller: _name, onChanged: (_) => _error.isEmpty ? null : _fail('')),
              const SizedBox(height: 16),
              Text('Gender', style: type(14, weight: 600, color: C.ink)),
              const SizedBox(height: 7),
              Row(
                spacing: 8,
                children: [for (final g in [Gender.male, Gender.female]) Expanded(child: _genderPill(g))],
              ),
              const SizedBox(height: 8),
              _genderPill(Gender.other),
              const SizedBox(height: 14),
              Semantics(
                liveRegion: true,
                child: Text(
                  _error.isEmpty ? 'Sets your 3D guide and starting weights.' : _error,
                  style: type(14, line: 19, weight: _error.isEmpty ? 400 : 600, color: _error.isEmpty ? C.grey : C.error),
                ),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  Widget _genderPill(Gender g) => ChoicePill(
        g.label,
        on: _gender == g,
        onTap: () => setState(() {
          _gender = g;
          _error = '';
        }),
      );

  /// A page without a figure: scrolling content and a button below it.
  List<Widget> _plain(List<Widget> content, Widget bottom) => [
        Expanded(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 28, 20, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: content))),
        SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: bottom)),
      ];

  List<Widget> _birthPage() => _plain([
        _intro('When were you born?', 'Your age decides which exercises are right for you.'),
        const SizedBox(height: 28),
        DateFields(
          day: _d,
          month: _m,
          year: _y,
          onChanged: (d, m, y) => setState(() {
            _d = d;
            _m = m;
            _y = y;
            _error = '';
          }),
        ),
        const SizedBox(height: 28),
        if (_age != null)
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('You are', style: type(16, weight: 600, color: C.ink)),
                Text('$_age', style: type(120, weight: 750, width: 122, line: 122, spacing: -4, color: C.ink, tabular: true)),
              ],
            ),
          ),
        _errorText(),
      ], PillButton('Continue', onTap: _next));

  List<Widget> _youngPage() => [
        _stage(400, '3D figure doing jumping jacks'),
        Expanded(
          child: Sheet(
            padding: const EdgeInsets.fromLTRB(20, 30, 20, 8),
            bottom: PillButton('Change birth date', light: true, onTap: _back),
            child: _intro('See you when you’re 10', 'This app is for ages 10 and up. Until then, running, climbing and playing every day is great training.'),
          ),
        ),
      ];

  Widget _card(String title, List<String> lines, {bool numbered = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(color: C.white, borderRadius: BorderRadius.circular(22)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: type(16, weight: 700, color: C.ink)),
            for (final (i, line) in lines.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (numbered) SizedBox(width: 20, child: Text('${i + 1}', style: type(15, line: 21, color: C.ink))),
                    Expanded(child: Text(line, style: type(15, line: 21, color: C.ink))),
                  ],
                ),
              ),
          ],
        ),
      );

  List<Widget> _parentPage() => _plain([
        _intro('Ask a parent first', 'You’re under 18, so a parent or guardian needs to say yes before we save anything about you.'),
        const SizedBox(height: 26),
        _card('What your parent will do', const [
          'Confirm they are an adult and your parent or guardian.',
          'See what we save and why.',
          'Say yes or no to your plan.',
        ], numbered: true),
        const SizedBox(height: 18),
        Text('Hand them this device when they are ready.', style: type(15, line: 21, color: C.grey)),
      ], PillButton('My parent is here', onTap: _next));

  List<Widget> _consentPage() => _plain(
        [
          _intro('For the parent or guardian', '${_name.text.trim()}, age $_age, wants a weekly exercise plan.'),
          const SizedBox(height: 22),
          _card('What we save', const [
            'Name, gender, birth date, height, weight and level, to choose safe exercises.',
            'The exercises they finish, to show their calendar.',
            'It all stays on this device. You can delete it in Profile at any time.',
          ]),
          const SizedBox(height: 18),
          MenuField(
            label: 'Year you were born',
            value: _parentYear,
            options: {for (var i = 0; i < 100; i++) DateTime.now().year - i: '${DateTime.now().year - i}'},
            onChanged: (v) => setState(() {
              _parentYear = v;
              _error = '';
            }),
          ),
          const SizedBox(height: 14),
          _errorText(),
        ],
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PillButton('I’m their parent, and I say yes', onTap: _next),
            Tap(onTap: () => _go(_Page.welcome), child: SizedBox(height: 48, child: Center(child: Text('No, not now', style: type(16, weight: 600, color: C.ink))))),
          ],
        ),
      );

  List<Widget> _kindPage() {
    final age = _age ?? 30;
    return [
      _title('Gym, yoga or both?'),
      _stage(323, '3D figure showing the kind of training you choose'),
      Expanded(
        child: Sheet(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          bottom: PillButton('Continue', onTap: _next),
          child: Column(
            children: [
              for (final (k, text) in [
                (Training.gym, age < 13 ? 'Bodyweight strength and active play.' : 'Strength, machines and cardio.'),
                (Training.yoga, age >= 65 ? 'Chair poses, balance and breathing.' : 'Poses, balance and breathing.'),
                (Training.both, 'Gym days with yoga in between.'),
              ])
                ChoiceCard(k.label, text,
                    on: _kind == k,
                    onTap: () => setState(() {
                          _kind = k;
                          _turn = 0;
                        })),
            ],
          ),
        ),
      ),
    ];
  }

  Widget _measure({required String name, required String value, required Widget button, required int amount, required int min, required int max, required ValueChanged<int> onChanged, bool faded = false}) => Column(
        children: [
          Row(
            children: [
              Text(name, style: type(16, weight: 700, color: C.ink)),
              const Spacer(),
              Text(value, style: type(30, weight: 750, width: 115, color: C.ink, tabular: true)),
              const SizedBox(width: 12),
              button,
            ],
          ),
          Opacity(
            opacity: faded ? .35 : 1,
            child: Slider(
              value: amount.toDouble(),
              min: min.toDouble(),
              max: max.toDouble(),
              divisions: max - min,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              semanticFormatterCallback: (_) => '$name $value',
              onChanged: (v) => onChanged(v.round()),
            ),
          ),
        ],
      );

  Widget _smallPill(String text, {required bool on, required VoidCallback onTap, String? label}) => Tap(
        onTap: onTap,
        label: label,
        radius: 22,
        color: on ? C.ink : C.ground,
        child: Container(
          height: 44,
          constraints: const BoxConstraints(minWidth: 52),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Center(widthFactor: 1, child: Text(text, style: type(15, weight: 700, color: on ? C.white : C.ink))),
        ),
      );

  List<Widget> _bodyPage() {
    final inches = (_cm / 2.54).round();
    return [
      _title('Your height and weight'),
      _stage(326, '3D figure standing at a height ruler. It grows as you change your height.'),
      Expanded(
        child: Sheet(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
          bottom: PillButton('Continue', onTap: _next),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _measure(
                name: 'Height',
                value: _feet ? '${inches ~/ 12}′ ${inches % 12}″' : '$_cm cm',
                button: _smallPill(_feet ? 'cm' : 'ft', on: false, label: _feet ? 'Show height in centimetres' : 'Show height in feet', onTap: () => setState(() => _feet = !_feet)),
                amount: _cm,
                min: 110,
                max: 210,
                onChanged: (v) => setState(() => _cm = v),
              ),
              const SizedBox(height: 6),
              _measure(
                name: 'Weight',
                value: _noKg ? 'Skipped' : '$_kg kg',
                button: _smallPill('Skip', on: _noKg, onTap: () => setState(() => _noKg = !_noKg)),
                amount: _kg,
                min: 20,
                max: 180,
                faded: _noKg,
                onChanged: (v) => setState(() {
                  _kg = v;
                  _noKg = false;
                }),
              ),
              Text(_kind == Training.yoga ? 'Not needed for yoga. You can skip it.' : 'Used to choose light starting weights.', style: type(14, line: 19, color: C.grey)),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _levelPage() {
    final yoga = _kind == Training.yoga;
    final texts = yoga
        ? const ['New to yoga, or back after a long break.', 'Practising most weeks for over six months.', 'Practising for years, steady in every pose.']
        : const ['New to training, or back after a long break.', 'Training most weeks for over six months.', 'Training for years, sure of my technique.'];
    return [
      _title(yoga ? 'How much yoga have you done?' : 'How much have you trained?'),
      _stage(290, '3D figure doing an exercise from the chosen level'),
      Expanded(
        child: Sheet(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          bottom: PillButton('See my plan', onTap: _next),
          child: Column(
            children: [for (var i = 0; i < 3; i++) ChoiceCard(levelNames[i], texts[i], on: _level == i, onTap: () => setState(() => _level = i))],
          ),
        ),
      ),
    ];
  }

  List<Widget> _planPage() {
    final plan = makePlan(_user), short = MediaQuery.sizeOf(context).height < 760;
    return [
      Expanded(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(header: true, child: Text('${_name.text.trim()}, your week is ready', style: heading(short ? 26 : 30))),
                          const SizedBox(height: 6),
                          for (final (label, text) in explainPlan(_user, plan))
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [Text(label, style: type(15, weight: 700, line: 20, color: C.ink)), Text(text, style: type(15, line: 20, color: C.softer))],
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Container(
                        decoration: const BoxDecoration(color: C.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final d in plan) _planRow(d),
                            const SizedBox(height: 12),
                            Text(
                              _minor ? 'Train with a coach or parent nearby. Stop if anything hurts.' : 'Pregnant, or have a heart condition, joint pain or a recent injury? Ask your doctor before you start.',
                              style: type(14, line: 19, color: C.grey),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      ColoredBox(
        color: C.white,
        child: SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 16), child: PillButton('Start my plan', onTap: _next))),
      ),
    ];
  }

  Widget _planRow(DayPlan d) {
    final tag = _kind == Training.both && !d.isRest ? (d.yoga ? 'Yoga, ' : 'Gym, ') : '';
    return Container(
      constraints: BoxConstraints(minHeight: math.max(38, stageHeight(context, 43))),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
      child: Row(
        children: [
          SizedBox(width: 48, child: Text(d.day.substring(0, 3), style: type(14, color: C.grey))),
          Expanded(
            child: Text.rich(
              TextSpan(children: [TextSpan(text: tag, style: type(16, weight: 450, color: C.grey)), TextSpan(text: d.focus)]),
              style: type(16, weight: d.isLight ? 450 : 700, color: C.ink),
            ),
          ),
          Text('${d.minutes} min', style: type(14, color: C.grey, tabular: true)),
        ],
      ),
    );
  }
}
