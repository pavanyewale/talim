import 'dart:math' as math;

/// Small immutable 3D vector used by the figure renderer.
class V3 {
  const V3(this.x, this.y, this.z);

  factory V3.of(List<double> v) => V3(v[0], v[1], v[2]);

  final double x, y, z;

  static const zero = V3(0, 0, 0);
  static const right = V3(1, 0, 0);

  V3 operator +(V3 o) => V3(x + o.x, y + o.y, z + o.z);
  V3 operator -(V3 o) => V3(x - o.x, y - o.y, z - o.z);
  V3 operator *(double k) => V3(x * k, y * k, z * k);
  V3 operator -() => V3(-x, -y, -z);

  /// `this + o * k`
  V3 plus(V3 o, double k) => V3(x + o.x * k, y + o.y * k, z + o.z * k);

  double dot(V3 o) => x * o.x + y * o.y + z * o.z;
  V3 cross(V3 o) =>
      V3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
  double get length => math.sqrt(x * x + y * y + z * z);
  V3 get unit {
    final l = length;
    return l == 0 ? this : V3(x / l, y / l, z / l);
  }

  V3 get mirrored => V3(-x, y, z);

  /// Rotates around the unit vector [axis].
  V3 rotate(V3 axis, double degrees) {
    if (degrees == 0) return this;
    final a = degrees * deg, c = math.cos(a), s = math.sin(a);
    return this * c + axis.cross(this) * s + axis * (axis.dot(this) * (1 - c));
  }
}

const deg = math.pi / 180;

/// Up and forward directions of a body part pitched forward by [l] degrees.
V3 upAt(double l) => V3(0, math.cos(l * deg), math.sin(l * deg));
V3 frontAt(double l) => V3(0, -math.sin(l * deg), math.cos(l * deg));
