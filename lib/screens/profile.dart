import 'package:material_ui/material_ui.dart';

import '../data/plan.dart';
import '../data/store.dart';
import '../data/user.dart';
import '../figure/figure_stage.dart';
import '../ui.dart';
import 'figure_view.dart';
import 'onboarding.dart';

enum _Field {
  name('First name'),
  gender('Gender'),
  born('Birth date'),
  cm('Height'),
  kg('Weight'),
  kind('Training'),
  level('Level');

  const _Field(this.label);
  final String label;
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _saved = false;

  String _value(UserProfile u, _Field f) => switch (f) {
        _Field.name => u.name,
        _Field.gender => u.gender == Gender.other ? 'Not given' : u.gender.label,
        _Field.born => '${u.born.day} ${monthNames[u.born.month - 1].substring(0, 3)} ${u.born.year} (${u.age})',
        _Field.cm => '${u.cm} cm',
        _Field.kg => u.kg == null ? 'Skipped' : '${u.kg} kg',
        _Field.kind => u.kind.label,
        _Field.level => levelNames[u.level],
      };

  Future<void> _edit(UserProfile user, _Field field) async {
    final store = StoreScope.read(context);
    final next = await showModalBottomSheet<UserProfile>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.white,
      constraints: const BoxConstraints(maxWidth: 480),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _EditSheet(user: user, field: field),
    );
    if (next == null || !mounted) return;
    store.saveUser(next);
    setState(() => _saved = true);
  }

  void _fullScreen(UserProfile user) => Navigator.of(context).push(page<void>(FigureViewScreen(female: user.gender == Gender.female)));

  Future<void> _delete() async {
    final store = StoreScope.read(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: C.white,
        title: Text('Delete everything?', style: heading(22)),
        content: Text('This removes your profile, plan and exercise history from this device. It can’t be undone.', style: type(16, line: 23, color: C.grey)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text('Keep it', style: type(16, weight: 700, color: C.ink))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('Delete', style: type(16, weight: 700, color: C.error))),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    store.deleteAll();
  }

  @override
  Widget build(BuildContext context) {
    final user = StoreScope.of(context).user;
    if (user == null) return const Scaffold();
    Widget link(String text, VoidCallback onTap, {Color color = C.ink}) => Tap(
          onTap: onTap,
          child: SizedBox(height: 48, child: Center(child: Text(text, style: type(16, weight: 600, color: color)))),
        );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 20, 0),
              child: Row(
                children: [
                  IconTap(Glyph.back, label: 'Back to today', onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 4),
                  Expanded(child: Semantics(header: true, child: Text(user.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: heading(30)))),
                ],
              ),
            ),
            SizedBox(
              height: stageHeight(context, 200),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FigureStage(id: 'idle', label: 'Your 3D guide. Drag to turn it.', female: user.gender == Gender.female, onTap: () => _fullScreen(user)),
                  Positioned(
                    right: 16,
                    bottom: 12,
                    child: IconTap(Glyph.expand, label: 'See full screen', color: C.white, onTap: () => _fullScreen(user)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Sheet(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final f in _Field.values)
                      Tap(
                        onTap: () => _edit(user, f),
                        radius: 0,
                        label: 'Change ${f.label.toLowerCase()}, now ${_value(user, f)}',
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 54),
                          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
                          child: Row(
                            spacing: 12,
                            children: [
                              Text(f.label, style: type(15, color: C.grey)),
                              Expanded(child: Text(_value(user, f), textAlign: TextAlign.end, style: type(17, weight: 700, color: C.ink))),
                              const GlyphIcon(Glyph.chevron, size: 16, stroke: 2.6, color: Color(0xFF6B747D)),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text(_saved ? 'Saved. Your week now matches these details.' : 'Your weekly plan updates when you change these.', style: type(14, line: 20, color: C.grey)),
                    ),
                    const SizedBox(height: 8),
                    link('Start again from Welcome', () => Navigator.of(context).push(page<void>(const OnboardingScreen()))),
                    link('Delete my data', _delete, color: C.error),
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

class _EditSheet extends StatefulWidget {
  const _EditSheet({required this.user, required this.field});
  final UserProfile user;
  final _Field field;

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  late UserProfile _draft = widget.user.copyWith(kg: widget.user.kg ?? 60);
  late final _name = TextEditingController(text: widget.user.name);
  late int? _d = widget.user.born.day, _m = widget.user.born.month, _y = widget.user.born.year;
  String _error = '';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final u = widget.user;
    void fail(String text) => setState(() => _error = text);
    final UserProfile next;
    switch (widget.field) {
      case _Field.name:
        final name = _name.text.trim();
        if (name.isEmpty) return fail('Type your first name.');
        next = u.copyWith(name: name);
      case _Field.born:
        final born = validBirthDate(_d, _m, _y);
        if (born == null) return fail('Check the day, month and year.');
        final age = ageOn(born, DateTime.now());
        if (age < 10) return fail('This app is for ages 10 and up.');
        if (age < 18 && u.age >= 18) return fail('Under 18s need a parent’s approval. Cancel, then start again from Welcome.');
        next = u.copyWith(born: born);
      case _Field.gender:
        next = u.copyWith(gender: _draft.gender);
      case _Field.cm:
        next = u.copyWith(cm: _draft.cm);
      case _Field.kg:
        next = u.copyWith(kg: _draft.kg);
      case _Field.kind:
        next = u.copyWith(kind: _draft.kind);
      case _Field.level:
        next = u.copyWith(level: _draft.level);
    }
    Navigator.of(context).pop(next);
  }

  Widget _choices<T>(Iterable<(T, String)> options, T now, UserProfile Function(T) pick) => Column(
        spacing: 8,
        children: [
          for (final (v, label) in options) SizedBox(width: double.infinity, child: ChoicePill(label, height: 56, size: 17, on: v == now, onTap: () => setState(() => _draft = pick(v)))),
        ],
      );

  Widget _slider(int value, String unit, int min, int max, UserProfile Function(int) pick) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('$value $unit', style: type(56, weight: 750, width: 118, line: 60, color: C.ink, tabular: true)),
          Slider(
            value: value.toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: max - min,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            semanticFormatterCallback: (v) => '${v.round()} $unit',
            onChanged: (v) => setState(() => _draft = pick(v.round())),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 24, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(header: true, child: Text(widget.field.label, style: heading(24))),
              const SizedBox(height: 20),
              switch (widget.field) {
                _Field.name => NameField(controller: _name, onSubmitted: _save),
                _Field.gender => _choices(Gender.values.map((g) => (g, g.label)), _draft.gender, (v) => _draft.copyWith(gender: v)),
                _Field.kind => _choices(Training.values.map((k) => (k, k.label)), _draft.kind, (v) => _draft.copyWith(kind: v)),
                _Field.level => _choices(levelNames.indexed, _draft.level, (v) => _draft.copyWith(level: v)),
                _Field.cm => _slider(_draft.cm, 'cm', 110, 210, (v) => _draft.copyWith(cm: v)),
                _Field.kg => _slider(_draft.kg!, 'kg', 20, 180, (v) => _draft.copyWith(kg: v)),
                _Field.born => DateFields(
                    day: _d,
                    month: _m,
                    year: _y,
                    color: C.ground,
                    onChanged: (d, m, y) => setState(() {
                      _d = d;
                      _m = m;
                      _y = y;
                      _error = '';
                    }),
                  ),
              },
              if (_error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 16), child: Semantics(liveRegion: true, child: Text(_error, style: type(15, weight: 600, line: 21, color: C.error)))),
              const SizedBox(height: 20),
              Row(
                spacing: 10,
                children: [
                  SizedBox(width: 112, child: PillButton('Cancel', light: true, onTap: () => Navigator.of(context).pop())),
                  Expanded(child: PillButton('Save', onTap: _save)),
                ],
              ),
            ],
          ),
        ),
      );
}
