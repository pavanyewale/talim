import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

abstract final class C {
  static const ink = Color(0xFF14181C);
  static const ground = Color(0xFFEDF0F2);
  static const white = Color(0xFFFFFFFF);
  static const grey = Color(0xFF535C65);
  static const softer = Color(0xFF48515A);
  static const line = Color(0xFFE3E7EA);
  static const track = Color(0xFFCBD2D8);
  static const chip = Color(0xFFDEE3E7);
  static const onInk = Color(0xFFC3CAD1);
  static const hot = Color(0xFFF0491C);
  static const hotText = Color(0xFFC22D08);
  static const error = Color(0xFFB02806);
  static const yoga = Color(0xFF4B7488);
}

/// Archivo is a variable font, so weight and width are set as axes.
TextStyle type(double size, {double weight = 400, double width = 100, double? line, double spacing = 0, Color? color, bool tabular = false}) => TextStyle(
      fontFamily: 'Archivo',
      fontSize: size,
      height: line == null ? null : line / size,
      letterSpacing: spacing,
      color: color,
      fontWeight: FontWeight.values[((weight / 100).round() - 1).clamp(0, 8)],
      fontVariations: [FontVariation('wght', weight), FontVariation('wdth', width)],
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );

TextStyle heading(double size) => type(size, weight: 750, width: 117, line: size * 1.15, spacing: size * -.015, color: C.ink);

ThemeData buildTheme() => ThemeData(
      fontFamily: 'Archivo',
      scaffoldBackgroundColor: C.ground,
      colorScheme: ColorScheme.fromSeed(seedColor: C.ink, primary: C.ink, surface: C.white, error: C.error),
      splashFactory: NoSplash.splashFactory,
      sliderTheme: const SliderThemeData(
        activeTrackColor: C.ink,
        inactiveTrackColor: C.track,
        thumbColor: C.ink,
        overlayColor: Color(0x1414181C),
        trackHeight: 5,
      ),
    );

/// Keeps the app phone-shaped on tablets and desktop browsers.
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context), size = media.size;
    final scaled = media.copyWith(textScaler: media.textScaler.clamp(maxScaleFactor: 1.35));
    if (size.width < 600 || size.height < 500) {
      final width = size.width.clamp(0.0, 480.0);
      return ColoredBox(
        color: C.ground,
        child: Center(
          child: SizedBox(width: width, child: MediaQuery(data: scaled.copyWith(size: Size(width, size.height)), child: child)),
        ),
      );
    }
    final h = (size.height - 48).clamp(0.0, 900.0);
    return ColoredBox(
      color: C.chip,
      child: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(36),
          child: SizedBox(
            width: 420,
            height: h,
            child: MediaQuery(data: scaled.copyWith(size: Size(420, h), padding: EdgeInsets.zero, viewPadding: EdgeInsets.zero), child: child),
          ),
        ),
      ),
    );
  }
}

/// A button's touch area with a visible focus ring and no Material styling.
class Tap extends StatelessWidget {
  const Tap({
    super.key,
    required this.onTap,
    required this.child,
    this.label,
    this.selected,
    this.color = Colors.transparent,
    this.radius = 30,
    this.border,
  });

  final VoidCallback? onTap;
  final Widget child;

  /// Replaces the text read by screen readers.
  final String? label;
  final bool? selected;
  final Color color;
  final double radius;
  final BorderSide? border;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Semantics(
          button: true,
          enabled: onTap != null,
          selected: selected,
          label: label,
          child: Material(
            color: color,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius), side: border ?? BorderSide.none),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              focusColor: C.hot.withValues(alpha: .35),
              child: label == null ? child : ExcludeSemantics(child: child),
            ),
          ),
        ),
      );
}

/// The tall pill button at the bottom of most screens.
class PillButton extends StatelessWidget {
  const PillButton(this.text, {super.key, required this.onTap, this.trailing, this.light = false});

  final String text;
  final String? trailing;
  final VoidCallback onTap;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final color = light ? C.ink : C.white;
    return Tap(
      onTap: onTap,
      color: light ? C.ground : C.ink,
      child: SizedBox(
        height: 60,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: trailing == null ? 8 : 26),
          child: Row(
            mainAxisAlignment: trailing == null ? MainAxisAlignment.center : MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(text, style: type(18, weight: 700, color: color)))),
              if (trailing != null) Text(trailing!, style: type(16, weight: 500, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}

/// A choice that fills with ink when picked.
class ChoicePill extends StatelessWidget {
  const ChoicePill(this.text, {super.key, required this.on, required this.onTap, this.height = 52, this.size = 16});
  final String text;
  final bool on;
  final VoidCallback onTap;
  final double height, size;

  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap,
        selected: on,
        radius: height / 2,
        color: on ? C.ink : C.ground,
        child: SizedBox(
          height: height,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(text, style: type(size, weight: 700, color: on ? C.white : C.ink))),
            ),
          ),
        ),
      );
}

/// A tall choice with a line of explanation.
class ChoiceCard extends StatelessWidget {
  const ChoiceCard(this.title, this.text, {super.key, required this.on, required this.onTap});
  final String title, text;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Tap(
          onTap: onTap,
          selected: on,
          radius: 22,
          color: on ? C.ink : C.ground,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 82),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title, style: type(19, weight: 700, width: 110, color: on ? C.white : C.ink)),
                  const SizedBox(height: 4),
                  Text(text, style: type(15, line: 20, color: on ? C.onInk : C.softer)),
                ],
              ),
            ),
          ),
        ),
      );
}

/// The white panel under the 3D figure. [bottom] stays in view while the rest
/// scrolls on short screens.
class Sheet extends StatelessWidget {
  const Sheet({super.key, required this.child, this.bottom, this.padding = const EdgeInsets.fromLTRB(20, 20, 20, 12), this.scroll = true});
  final Widget child;
  final Widget? bottom;
  final EdgeInsets padding;
  final bool scroll;

  @override
  Widget build(BuildContext context) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(color: C.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: scroll ? SingleChildScrollView(padding: padding, child: child) : Padding(padding: padding, child: child)),
              if (bottom != null) Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), child: bottom),
            ],
          ),
        ),
      );
}

/// Height for a figure drawn at [design] on an 844-high phone.
double stageHeight(BuildContext context, double design) {
  final media = MediaQuery.of(context);
  final spare = media.size.height - media.viewPadding.vertical * .6 - 844;
  return (design + spare * .55).clamp(design * .5, design * 1.35);
}

enum Glyph { back, close, left, right, calendar, person, chevron, check, plus, minus, expand }

/// Line icons from the design, drawn on a 22-unit grid.
class GlyphIcon extends StatelessWidget {
  const GlyphIcon(this.glyph, {super.key, this.size = 22, this.color = C.ink, this.stroke = 2});
  final Glyph glyph;
  final double size, stroke;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _GlyphPainter(glyph, color, stroke));
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.color, this.stroke);
  final Glyph glyph;
  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 22);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void line(List<Offset> pts) => canvas.drawPath(Path()..addPolygon(pts, false), p);
    switch (glyph) {
      case Glyph.back || Glyph.left:
        line(const [Offset(13, 4), Offset(6, 11), Offset(13, 18)]);
      case Glyph.right || Glyph.chevron:
        line(const [Offset(9, 4), Offset(16, 11), Offset(9, 18)]);
      case Glyph.close:
        line(const [Offset(5, 5), Offset(17, 17)]);
        line(const [Offset(17, 5), Offset(5, 17)]);
      case Glyph.check:
        line(const [Offset(3, 11.5), Offset(8.5, 17), Offset(19, 5)]);
      case Glyph.plus:
        line(const [Offset(4, 11), Offset(18, 11)]);
        line(const [Offset(11, 4), Offset(11, 18)]);
      case Glyph.minus:
        line(const [Offset(4, 11), Offset(18, 11)]);
      case Glyph.expand:
        line(const [Offset(12.5, 4), Offset(18, 4), Offset(18, 9.5)]);
        line(const [Offset(9.5, 18), Offset(4, 18), Offset(4, 12.5)]);
        line(const [Offset(18, 4), Offset(13, 9)]);
        line(const [Offset(4, 18), Offset(9, 13)]);
      case Glyph.calendar:
        canvas.drawRRect(RRect.fromLTRBR(3, 4.5, 19, 19, const Radius.circular(3)), p);
        line(const [Offset(3, 9.5), Offset(19, 9.5)]);
        line(const [Offset(7.5, 2.5), Offset(7.5, 6.5)]);
        line(const [Offset(14.5, 2.5), Offset(14.5, 6.5)]);
      case Glyph.person:
        canvas.drawCircle(const Offset(11, 7.5), 3.8, p);
        canvas.drawPath(Path()..moveTo(4, 19)..cubicTo(4.6, 15.4, 7.4, 13.4, 11, 13.4)..cubicTo(14.6, 13.4, 17.4, 15.4, 18, 19), p);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.color != color || old.glyph != glyph;
}

class IconTap extends StatelessWidget {
  const IconTap(this.glyph, {super.key, required this.label, required this.onTap, this.color = Colors.transparent, this.stroke = 2, this.size = 22, this.width = 48});
  final Glyph glyph;
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final double stroke, size, width;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Tap(
          onTap: onTap,
          label: label,
          color: color,
          radius: 24,
          child: SizedBox(
            width: width,
            height: 48,
            child: Center(child: GlyphIcon(glyph, size: size, stroke: stroke, color: onTap == null ? C.ink.withValues(alpha: .3) : C.ink)),
          ),
        ),
      );
}

/// The seated figure whose legs are a barbell.
class TalimMark extends StatelessWidget {
  const TalimMark({super.key, this.size = 46});
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: const _MarkPainter());
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    final fill = Paint()..color = C.ink;
    Paint stroke(double w) => Paint()
      ..color = C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(const Offset(50, 23), 10.5, Paint()..color = C.hot);
    canvas.drawPath(Path()..moveTo(27, 70)..cubicTo(29, 51, 38, 42, 50, 42)..cubicTo(62, 42, 71, 51, 73, 70), stroke(10));
    canvas.drawLine(const Offset(8, 77), const Offset(92, 77), stroke(8));
    for (final x in const [13.0, 78.0]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, 61, 9, 32), const Radius.circular(4)), fill);
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) => false;
}

/// A label above a menu, used for dates.
class MenuField extends StatelessWidget {
  const MenuField({super.key, required this.label, required this.value, required this.options, required this.onChanged, this.color = C.white});
  final String label;
  final int? value;
  final Map<int, String> options;
  final ValueChanged<int> onChanged;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(child: Text(label, style: type(14, weight: 600, color: C.ink))),
          const SizedBox(height: 7),
          Semantics(
            label: label,
            child: Container(
              height: 60,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
              padding: const EdgeInsets.only(left: 12, right: 6),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: value,
                  isExpanded: true,
                  menuMaxHeight: 380,
                  borderRadius: BorderRadius.circular(18),
                  dropdownColor: C.white,
                  iconEnabledColor: C.ink,
                  hint: Text(label, style: type(18, weight: 600, color: C.grey), maxLines: 1),
                  style: type(18, weight: 600, color: C.ink),
                  items: [for (final e in options.entries) DropdownMenuItem(value: e.key, child: Text(e.value, maxLines: 1, overflow: TextOverflow.ellipsis))],
                  onChanged: (v) => v == null ? null : onChanged(v),
                ),
              ),
            ),
          ),
        ],
      );
}

/// Day, month and year menus side by side.
class DateFields extends StatelessWidget {
  const DateFields({super.key, required this.day, required this.month, required this.year, required this.onChanged, this.color = C.white});
  final int? day, month, year;
  final void Function(int? d, int? m, int? y) onChanged;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().year;
    return Row(
      children: [
        SizedBox(width: 82, child: MenuField(label: 'Day', value: day, color: color, options: {for (var i = 1; i <= 31; i++) i: '$i'}, onChanged: (v) => onChanged(v, month, year))),
        const SizedBox(width: 8),
        Expanded(child: MenuField(label: 'Month', value: month, color: color, options: {for (var i = 1; i <= 12; i++) i: monthNames[i - 1]}, onChanged: (v) => onChanged(day, v, year))),
        const SizedBox(width: 8),
        SizedBox(width: 104, child: MenuField(label: 'Year', value: year, color: color, options: {for (var i = 0; i < 96; i++) now - i: '${now - i}'}, onChanged: (v) => onChanged(day, month, v))),
      ],
    );
  }
}

class NameField extends StatelessWidget {
  const NameField({super.key, required this.controller, this.onChanged, this.onSubmitted});
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        onChanged: onChanged,
        onSubmitted: (_) => onSubmitted?.call(),
        textCapitalization: TextCapitalization.words,
        autofillHints: const [AutofillHints.givenName],
        inputFormatters: [LengthLimitingTextInputFormatter(20)],
        style: type(22, weight: 700, color: C.ink),
        cursorColor: C.ink,
        decoration: InputDecoration(
          labelText: 'First name',
          labelStyle: type(16, weight: 600, color: C.grey),
          filled: true,
          fillColor: C.ground,
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
        ),
      );
}

const monthNames = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

/// "Saturday 26 December"
String longDate(DateTime d) => '${const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][d.weekday - 1]} ${d.day} ${monthNames[d.month - 1]}';

/// "0:45" or "2:05"
String clock(int seconds) => '${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}';

PageRoute<T> page<T>(Widget child) => MaterialPageRoute<T>(builder: (_) => child);
