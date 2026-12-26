import 'vec.dart';

enum Shape { ball, tube, box }

/// One solid in the scene. Balls and tubes stretch from [a] to [b]; the radius
/// changes from [ra] to [rb] on the way.
class Solid {
  const Solid(this.shape, this.a, this.b, this.x, this.y, this.z, this.size,
      this.ra, this.rb, this.color, this.gloss);

  final Shape shape;
  final V3 a, b, x, y, z, size;
  final double ra, rb, gloss;
  final V3 color;

  Solid mirrored() => Solid(shape, a.mirrored, b.mirrored, x.mirrored,
      y.mirrored, z.mirrored, size, ra, rb, color, gloss);

  Solid scaled(double k) =>
      Solid(shape, a * k, b * k, x, y, z, size * k, ra, rb, color, gloss);
}

abstract final class Tint {
  static const body = V3(.80, .82, .845);
  static const joint = V3(.70, .725, .755);
  static const dark = V3(.13, .145, .165);
  static const hair = V3(.20, .165, .15);
  static const shoe = V3(.10, .115, .13);
  static const hot = V3(.96, .27, .09);
  static const frame = V3(.20, .225, .255);
  static const pad = V3(.115, .125, .145);
  static const steel = V3(.66, .69, .725);
  static const plate = V3(.165, .18, .205);
  static const belt = V3(.25, .27, .30);
  static const mat = V3(.36, .50, .56);
}

/// Collects the solids that make up one frame.
class Scene {
  final List<Solid> solids = [];

  /// Height of the person in centimetres, used by the height ruler.
  double tall = 175;

  void cap(V3 a, V3 b, double r, V3 color, [double? r2]) =>
      _along(Shape.ball, a, b, r, r2 ?? r, color, .35);

  void cyl(V3 a, V3 b, double r, V3 color) =>
      _along(Shape.tube, a, b, r, r, color, .5);

  void _along(
      Shape shape, V3 a, V3 b, double r, double r2, V3 color, double gloss) {
    final y = (b - a).unit;
    final ref = y.y.abs() > .95 ? V3.right : const V3(0, 1, 0);
    final x = ref.cross(y).unit;
    solids.add(Solid(shape, a, b, x, y, x.cross(y), const V3(1, 1, 1), r, r2,
        color, identical(color, Tint.steel) ? 1 : gloss));
  }

  void box(V3 c, V3 half, V3 color, [double pitch = 0]) => solids.add(Solid(
      Shape.box, c, c, V3.right, upAt(pitch), frontAt(pitch), half, 1, 1,
      color, .3));

  void ell(V3 c, V3 x, V3 y, V3 z, V3 radii, V3 color) => solids
      .add(Solid(Shape.ball, c, c, x, y, z, radii, 1, 1, color, .3));

  /// A tapered capsule squashed to [k] of its width along [z].
  void flat(V3 a, V3 b, V3 x, V3 y, V3 z, double r, double r2, double k,
          V3 color) =>
      solids.add(
          Solid(Shape.ball, a, b, x, y, z, V3(1, 1, k), r, r2, color, .3));
}
