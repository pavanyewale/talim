import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'motions.dart';
import 'scene.dart';
import 'vec.dart';

/// Where the camera is for one frame.
class CameraView {
  const CameraView(this.cam, {required this.yaw, required this.pitch, this.depth = 0});
  final Camera cam;
  final double yaw, pitch, depth;
}

class _Rings {
  _Rings(this.across, this.rows, this.dir, this.end);
  final int across, rows;
  final Float64List dir; // unit x, y, z
  final Float64List end; // 1 at the far end, 0 at the near end

  static final _cache = <int, _Rings>{};

  /// A sphere cut at its equator, with [body] extra rings between the halves.
  static _Rings ball(int n, int m, int body) =>
      _cache.putIfAbsent(n * 10000 + m * 100 + body, () {
        final v = <(double, double)>[
          for (var j = 0; j <= m; j++) (j / m * math.pi / 2, 1),
          for (var j = 1; j < body; j++) (math.pi / 2, 1 - j / body),
          for (var j = body == 0 ? 1 : 0; j <= m; j++)
            (math.pi / 2 + j / m * math.pi / 2, 0),
        ];
        final dir = Float64List(v.length * (n + 1) * 3);
        final end = Float64List(v.length * (n + 1));
        var i = 0;
        for (final (a, e) in v) {
          for (var k = 0; k <= n; k++, i++) {
            final t = k / n * 2 * math.pi;
            dir[i * 3] = math.sin(a) * math.cos(t);
            dir[i * 3 + 1] = math.cos(a);
            dir[i * 3 + 2] = math.sin(a) * math.sin(t);
            end[i] = e;
          }
        }
        return _Rings(n + 1, v.length, dir, end);
      });
}

/// Draws solids as lit triangles, far to near, straight onto a canvas. It needs
/// no GPU plugin, so the figure looks the same on the web, iOS and Android.
class FigureRenderer {
  static const _maxVertices = 65000;
  static const _buckets = 4096;

  final Float32List _xy = Float32List(_maxVertices * 2);
  final Float32List _shade = Float32List(_maxVertices * 2);
  final Int32List _colors = Int32List(_maxVertices);
  final Float32List _depth = Float32List(_maxVertices);
  final Uint8List _front = Uint8List(_maxVertices);
  final Uint8List _lit = Uint8List(_maxVertices);
  Uint16List _tri = Uint16List(1 << 17);
  Uint16List _shadow = Uint16List(1 << 17);
  Uint16List _sorted = Uint16List(1 << 17);
  Float32List _triDepth = Float32List((1 << 17) ~/ 3);
  final Int32List _count = Int32List(_buckets + 1);
  int _nv = 0, _nt = 0, _ns = 0;

  /// Moves the current solid slightly towards the camera when sorting, so that
  /// clothes and muscles cover the skin under them without a speckled edge.
  double _lift = 0;

  // Camera state for the current frame.
  double _w = 0, _h = 0, _sx = 0, _sy = 0;
  late V3 _eye, _cx, _cy, _cz;
  static final V3 _light = const V3(.38, .86, .42).unit;
  static final V3 _back = const V3(-.7, .15, -.35).unit;

  void paint(ui.Canvas canvas, ui.Size size, Scene scene, CameraView view) {
    _w = size.width;
    _h = size.height;
    final (_, height, halfW, halfH) = view.cam;
    final tan = math.tan(13 * deg), aspect = _w / _h;
    final dist = math.max(halfH / tan, halfW / (tan * aspect)) + .35;
    final target = V3(0, height, view.depth);
    final cp = math.cos(view.pitch);
    _eye = target +
        V3(math.sin(view.yaw) * cp, math.sin(view.pitch),
                math.cos(view.yaw) * cp) *
            dist;
    _cz = (_eye - target).unit;
    _cx = const V3(0, 1, 0).cross(_cz).unit;
    _cy = _cz.cross(_cx);
    _sy = _h / 2 / tan;
    _sx = _sy;

    // Floor mats go first so that the shadow falls on them.
    _clear();
    for (final s in scene.solids) {
      if (identical(s.color, Tint.mat)) _add(s, false);
    }
    if (_nt > 0) _flush(canvas);

    _clear();
    for (final s in scene.solids) {
      if (!identical(s.color, Tint.mat)) _add(s, true);
    }
    _drawShadow(canvas);
    _flush(canvas);
  }

  void _clear() => _nv = _nt = _ns = 0;

  void _add(Solid s, bool shadow) {
    _lift = identical(s.color, Tint.hot)
        ? .022
        : identical(s.color, Tint.dark)
            ? .014
            : identical(s.color, Tint.hair)
                ? .012
                : 0;
    switch (s.shape) {
      case Shape.ball:
        _addBall(s, shadow);
      case Shape.tube:
        _addTube(s, shadow);
      case Shape.box:
        _addBox(s, shadow);
    }
  }

  void _addBall(Solid s, bool shadow) {
    final r = math.max(s.ra, s.rb);
    final wide = r * math.max(s.size.x, s.size.z), tall = r * s.size.y;
    final n = (10 + wide * 190).round().clamp(10, 30);
    final m = (4 + tall * 70).round().clamp(4, 13);
    final body = ((s.b - s.a).length / .022).round().clamp(0, 60);
    final g = _Rings.ball(n, m, body);
    final base = _nv, total = g.across * g.rows;
    if (base + total > _maxVertices) return;
    final d = g.dir;
    for (var i = 0; i < total; i++) {
      final e = g.end[i], k = s.ra + (s.rb - s.ra) * e;
      _vertex(s, e, d[i * 3], d[i * 3 + 1], d[i * 3 + 2], k);
    }
    _grid(base, g.across, g.rows, shadow);
  }


  void _vertex(Solid s, double e, double dx, double dy, double dz, double r) {
    final x = dx * s.size.x * r, y = dy * s.size.y * r, z = dz * s.size.z * r;
    final nx = dx / s.size.x, ny = dy / s.size.y, nz = dz / s.size.z;
    _put(
        s.a.x + (s.b.x - s.a.x) * e + s.x.x * x + s.y.x * y + s.z.x * z,
        s.a.y + (s.b.y - s.a.y) * e + s.x.y * x + s.y.y * y + s.z.y * z,
        s.a.z + (s.b.z - s.a.z) * e + s.x.z * x + s.y.z * y + s.z.z * z,
        s.x.x * nx + s.y.x * ny + s.z.x * nz,
        s.x.y * nx + s.y.y * ny + s.z.y * nz,
        s.x.z * nx + s.y.z * ny + s.z.z * nz,
        s.color,
        s.gloss);
  }

  void _addTube(Solid s, bool shadow) {
    final r = s.ra, n = (10 + r * 90).round().clamp(10, 32);
    final rows = ((s.b - s.a).length / .05).ceil().clamp(1, 44);
    final caps = (r / .05).ceil().clamp(1, 5);
    if (_nv + (rows + 1 + 2 * (caps + 1)) * (n + 1) > _maxVertices) return;
    void ring(V3 c, double radius, V3? normal) {
      for (var i = 0; i <= n; i++) {
        final t = i / n * 2 * math.pi;
        final d = s.x * math.cos(t) + s.z * math.sin(t);
        final p = c.plus(d, radius), q = normal ?? d;
        _put(p.x, p.y, p.z, q.x, q.y, q.z, s.color, s.gloss);
      }
    }

    var base = _nv;
    for (var j = 0; j <= rows; j++) {
      ring(s.a.plus(s.b - s.a, j / rows), r, null);
    }
    _grid(base, n + 1, rows + 1, shadow);
    for (final (c, q) in [(s.a, -s.y), (s.b, s.y)]) {
      base = _nv;
      for (var j = 0; j <= caps; j++) {
        ring(c, r * j / caps, q);
      }
      _grid(base, n + 1, caps + 1, shadow);
    }
  }

  void _addBox(Solid s, bool shadow) {
    final hx = s.x * s.size.x, hy = s.y * s.size.y, hz = s.z * s.size.z;
    void face(V3 n, V3 p, V3 q) {
      final nu = (p.length * 2 / .08).ceil().clamp(1, 26);
      final nv = (q.length * 2 / .08).ceil().clamp(1, 26);
      final base = _nv, unit = n.unit;
      if (base + (nu + 1) * (nv + 1) > _maxVertices) return;
      for (var j = 0; j <= nv; j++) {
        for (var i = 0; i <= nu; i++) {
          final v = (s.a + n).plus(p, i / nu * 2 - 1).plus(q, j / nv * 2 - 1);
          _put(v.x, v.y, v.z, unit.x, unit.y, unit.z, s.color, s.gloss);
        }
      }
      _grid(base, nu + 1, nv + 1, shadow);
    }

    face(hx, hy, hz);
    face(-hx, hy, hz);
    face(hy, hx, hz);
    face(-hy, hx, hz);
    face(hz, hx, hy);
    face(-hz, hx, hy);
  }

  /// Projects and lights one vertex.
  void _put(double x, double y, double z, double nx, double ny, double nz,
      V3 color, double gloss) {
    final i = _nv++;
    final ln = 1 / math.sqrt(nx * nx + ny * ny + nz * nz);
    nx *= ln;
    ny *= ln;
    nz *= ln;
    var vx = _eye.x - x, vy = _eye.y - y, vz = _eye.z - z;
    final dist = vx * _cz.x + vy * _cz.y + vz * _cz.z;
    final k = 1 / dist;
    _xy[i * 2] = _w / 2 - (vx * _cx.x + vy * _cx.y + vz * _cx.z) * k * _sx;
    _xy[i * 2 + 1] = _h / 2 + (vx * _cy.x + vy * _cy.y + vz * _cy.z) * k * _sy;
    _depth[i] = dist - _lift;
    final lv = 1 / math.sqrt(vx * vx + vy * vy + vz * vz);
    vx *= lv;
    vy *= lv;
    vz *= lv;
    final nv = nx * vx + ny * vy + nz * vz;
    _front[i] = nv > 0 ? 1 : 0;

    final nl = nx * _light.x + ny * _light.y + nz * _light.z;
    _lit[i] = nl > 0 ? 1 : 0;
    // Shadow point: slide down the light direction to the floor.
    final drop = math.max(y, 0) / _light.y;
    final gx = _eye.x - (x - _light.x * drop), gy = _eye.y - .003;
    final gz = _eye.z - (z - _light.z * drop);
    final gk = 1 / (gx * _cz.x + gy * _cz.y + gz * _cz.z);
    _shade[i * 2] = _w / 2 - (gx * _cx.x + gy * _cx.y + gz * _cx.z) * gk * _sx;
    _shade[i * 2 + 1] =
        _h / 2 + (gx * _cy.x + gy * _cy.y + gz * _cy.z) * gk * _sy;
    if (nv <= -.25) {
      _colors[i] = 0xFF000000;
      return;
    }

    var d = nl * .6 + .4;
    d = d < 0 ? 0 : d * d;
    final sky = .45 + .55 * (ny * .5 + .5);
    final rim = math.max(nx * _back.x + ny * _back.y + nz * _back.z, 0.0);
    var hx = _light.x + vx, hy = _light.y + vy, hz = _light.z + vz;
    final lh = 1 / math.sqrt(hx * hx + hy * hy + hz * hz);
    hx *= lh;
    hy *= lh;
    hz *= lh;
    var sp = math.max(nx * hx + ny * hy + nz * hz, 0.0);
    sp *= sp; // 2
    sp *= sp; // 4
    final sp4 = sp;
    sp *= sp; // 8
    sp *= sp; // 16
    sp *= sp; // 32
    sp *= sp4; // 36
    final fr = 1 - math.max(nv, 0.0);
    final add = sp * gloss * .35 + fr * fr * fr * .10 * (ny * .5 + .8);
    int channel(double c, double sky0, double sun, double back) {
      final v = c * (sky0 * sky + sun * d + back * rim) + add;
      // Close to pow(v, .93), which the design uses to lift the shadows.
      final g = v <= 0 ? 0.0 : v * (1.075 - .075 * math.min(v, 1.0));
      final n = (g * 255).round();
      return n > 255 ? 255 : n;
    }

    _colors[i] = 0xFF000000 |
        channel(color.x, .36, .86, .12) << 16 |
        channel(color.y, .39, .83, .14) << 8 |
        channel(color.z, .44, .78, .17);
  }

  /// Adds the triangles between rows of vertices laid out as a grid.
  void _grid(int base, int across, int rows, bool shadow) {
    for (var j = 0; j < rows - 1; j++) {
      for (var i = 0; i < across - 1; i++) {
        final a = base + j * across + i, b = a + across;
        _triangle(a, b, a + 1, shadow);
        _triangle(b, b + 1, a + 1, shadow);
      }
    }
  }

  void _triangle(int a, int b, int c, bool shadow) {
    if (_front[a] + _front[b] + _front[c] > 0) {
      if ((_nt + 1) * 3 > _tri.length) _grow();
      _tri[_nt * 3] = a;
      _tri[_nt * 3 + 1] = b;
      _tri[_nt * 3 + 2] = c;
      _triDepth[_nt] = _depth[a] + _depth[b] + _depth[c];
      _nt++;
    }
    if (shadow && _lit[a] + _lit[b] + _lit[c] > 0) {
      if ((_ns + 1) * 3 > _shadow.length) _grow();
      _shadow[_ns * 3] = a;
      _shadow[_ns * 3 + 1] = b;
      _shadow[_ns * 3 + 2] = c;
      _ns++;
    }
  }

  void _grow() {
    final size = _tri.length * 2;
    _tri = Uint16List(size)..setAll(0, _tri);
    _shadow = Uint16List(size)..setAll(0, _shadow);
    _sorted = Uint16List(size);
    _triDepth = Float32List(size ~/ 3 + 1)..setAll(0, _triDepth);
  }

  void _drawShadow(ui.Canvas canvas) {
    if (_ns == 0) return;
    final v = ui.Vertices.raw(ui.VertexMode.triangles,
        Float32List.sublistView(_shade, 0, _nv * 2),
        indices: Uint16List.sublistView(_shadow, 0, _ns * 3));
    canvas.saveLayer(
        ui.Offset.zero & ui.Size(_w, _h),
        ui.Paint()
          ..color = const ui.Color(0x26000000)
          ..imageFilter = ui.ImageFilter.blur(
              sigmaX: 1.6, sigmaY: 1.6, tileMode: ui.TileMode.decal));
    canvas.drawVertices(v, ui.BlendMode.src,
        ui.Paint()..color = const ui.Color(0xFF05080A));
    canvas.restore();
    v.dispose();
  }

  /// Sorts far to near with a counting sort, then draws in one call.
  void _flush(ui.Canvas canvas) {
    if (_nt == 0) return;
    var lo = double.infinity, hi = double.negativeInfinity;
    for (var i = 0; i < _nt; i++) {
      final d = _triDepth[i];
      if (d < lo) lo = d;
      if (d > hi) hi = d;
    }
    final k = (_buckets - 1) / math.max(hi - lo, 1e-6);
    _count.fillRange(0, _count.length, 0);
    for (var i = 0; i < _nt; i++) {
      _count[((hi - _triDepth[i]) * k).toInt() + 1]++;
    }
    for (var i = 1; i < _count.length; i++) {
      _count[i] += _count[i - 1];
    }
    for (var i = 0; i < _nt; i++) {
      final at = _count[((hi - _triDepth[i]) * k).toInt()]++ * 3;
      _sorted[at] = _tri[i * 3];
      _sorted[at + 1] = _tri[i * 3 + 1];
      _sorted[at + 2] = _tri[i * 3 + 2];
    }
    final v = ui.Vertices.raw(ui.VertexMode.triangles,
        Float32List.sublistView(_xy, 0, _nv * 2),
        colors: Int32List.sublistView(_colors, 0, _nv),
        indices: Uint16List.sublistView(_sorted, 0, _nt * 3));
    canvas.drawVertices(v, ui.BlendMode.dst, ui.Paint());
    v.dispose();
  }
}
