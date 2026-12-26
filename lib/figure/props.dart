import 'body.dart';
import 'scene.dart';
import 'vec.dart';

/// Draws equipment. [u] is how far into the rep, [t] the running cycle count.
typedef PropBuilder = void Function(Scene d, Joints j, double u, double t);

const _sides = [-1.0, 1.0];
V3 _q(double y, double z) => V3(0, y, z);

void _dumbbell(Scene d, V3 grip, V3 axis) {
  final a = grip.plus(axis, -.12), b = grip.plus(axis, .12);
  d.cyl(a, b, .016, Tint.steel);
  d.cyl(a, a.plus(axis, .075), .06, Tint.plate);
  d.cyl(b, b.plus(axis, -.075), .06, Tint.plate);
}

void _barbell(Scene d, V3 c) {
  const r = .225;
  V3 at(double x) => c + V3(x, 0, 0);
  d.cyl(at(-1.02), at(1.02), .015, Tint.steel);
  for (final s in _sides) {
    d.cyl(at(s * .72), at(s * .77), r, Tint.plate);
    d.cyl(at(s * .785), at(s * .825), r * .8, Tint.plate);
    d.cyl(at(s * .70), at(s * .72), .04, Tint.steel);
    d.cyl(at(s * .825), at(s * .832), r * .3, Tint.steel);
  }
}

void _stack(Scene d, double z, double lift, double h) {
  for (final s in _sides) {
    d.cyl(V3(s * .09, .06, z), V3(s * .09, h, z), .012, Tint.steel);
  }
  for (var i = 0; i < 9; i++) {
    d.box(V3(0, .12 + i * .062 + (i > 3 ? lift : 0), z),
        const V3(.15, .028, .06), Tint.plate);
  }
}

void _tower(Scene d, double z, double h, double lift) {
  for (final s in _sides) {
    d.box(V3(s * .24, h / 2, z), V3(.028, h / 2, .04), Tint.frame);
    d.box(V3(s * .24, .03, z - .1), const V3(.035, .03, .34), Tint.frame);
  }
  d.box(V3(0, h, z), const V3(.27, .035, .045), Tint.frame);
  d.box(V3(0, .03, z), const V3(.24, .03, .035), Tint.frame);
  _stack(d, z, lift, h - .03);
}

void _bench(Scene d) {
  d.box(const V3(0, .41, .02), const V3(.17, .04, .20), Tint.pad);
  d.box(const V3(0, .82, -.19), const V3(.15, .36, .035), Tint.pad, -6);
  d.box(const V3(0, .21, 0), const V3(.035, .18, .05), Tint.frame);
  d.box(const V3(0, .03, -.02), const V3(.035, .03, .40), Tint.frame);
  for (final z in const [-.38, .34]) {
    d.box(V3(0, .03, z), const V3(.23, .03, .035), Tint.frame);
  }
  d.cap(const V3(0, .10, -.3), const V3(0, .6, -.23), .025, Tint.frame);
}

void treadmill(Scene d, Joints j, double u, double t) {
  d.box(const V3(0, .09, -.05), const V3(.30, .055, .80), Tint.frame);
  d.box(const V3(0, .15, -.05), const V3(.225, .012, .78), Tint.belt);
  for (var i = 0; i < 8; i++) {
    final z = .72 - ((i / 8 + t * .40) % 1) * 1.52;
    d.box(V3(0, .163, z), const V3(.22, .002, .008), const V3(.42, .45, .49));
  }
  for (final s in _sides) {
    d.box(V3(s * .27, .16, -.05), const V3(.04, .018, .79), Tint.pad);
    d.cap(V3(s * .31, .12, .62), V3(s * .31, 1.22, .74), .026, Tint.frame);
    d.cap(V3(s * .31, 1.10, .72), V3(s * .31, 1.08, .32), .02, Tint.pad);
  }
  d.box(const V3(0, 1.26, .76), const V3(.33, .10, .025), Tint.pad, -25);
  d.box(const V3(0, 1.265, .742), const V3(.17, .06, .02),
      const V3(.45, .52, .58), -25);
}

void exerciseBike(Scene d, Joints j, double u, double t) {
  const c = V3(0, .42, .07);
  d.cyl(const V3(-.035, .40, .52), const V3(.035, .40, .52), .25, Tint.plate);
  d.cyl(const V3(-.042, .40, .52), const V3(.042, .40, .52), .07, Tint.steel);
  d.cyl(V3(-.05, c.y, c.z), V3(.05, c.y, c.z), .10, Tint.frame);
  d.cap(const V3(0, .10, -.36), const V3(0, .12, .68), .035, Tint.frame);
  d.box(const V3(0, .04, -.42), const V3(.25, .03, .035), Tint.frame);
  d.box(const V3(0, .04, .72), const V3(.22, .03, .035), Tint.frame);
  d.cap(const V3(0, .12, -.18), const V3(0, .80, -.27), .032, Tint.frame);
  d.cap(c, const V3(0, .12, .2), .03, Tint.frame);
  d.cap(const V3(0, .42, .35), const V3(0, 1.05, .38), .032, Tint.frame);
  d.cap(c, const V3(0, .55, .36), .03, Tint.frame);
  d.ell(const V3(0, .845, -.28), V3.right, const V3(0, 1, 0),
      const V3(0, 0, 1), const V3(.11, .045, .15), Tint.pad);
  d.cap(const V3(-.21, 1.13, .42), const V3(.21, 1.13, .42), .018, Tint.pad);
  d.box(const V3(0, 1.17, .46), const V3(.09, .06, .015), Tint.pad, -30);
  for (final s in _sides) {
    final a = j.foot[s > 0 ? 0 : 1], e = V3(s * .06, a.y - .075, a.z + .07);
    d.cap(V3(s * .06, c.y, c.z), e, .014, Tint.steel);
    d.box(e + V3(s * .06, 0, 0), const V3(.055, .012, .045), Tint.pad);
  }
}

void benchPress(Scene d, Joints j, double u, double t) {
  d.box(const V3(0, .42, -.25), const V3(.145, .035, .60), Tint.pad);
  for (final z in const [.2, -.7]) {
    d.box(V3(0, .21, z), const V3(.03, .19, .03), Tint.frame);
    d.box(V3(0, .03, z), const V3(.23, .025, .035), Tint.frame);
  }
  for (final s in _sides) {
    d.box(V3(s * .52, .53, -.74), const V3(.028, .53, .03), Tint.frame);
    d.box(V3(s * .52, .03, -.66), const V3(.035, .03, .22), Tint.frame);
    d.box(V3(s * .52, 1.03, -.70), const V3(.02, .03, .05), Tint.steel);
  }
  d.box(const V3(0, .30, -.76), const V3(.52, .025, .025), Tint.frame);
  _barbell(d, j.midGrip);
}

void seatedDumbbells(Scene d, Joints j, double u, double t) {
  _bench(d);
  dumbbellsAcross(d, j, u, t);
}

void dumbbellsAcross(Scene d, Joints j, double u, double t) {
  for (final g in j.grip) {
    _dumbbell(d, g, V3.right);
  }
}

void dumbbellsForward(Scene d, Joints j, double u, double t) {
  for (final g in j.grip) {
    _dumbbell(d, g, const V3(0, 0, 1));
  }
}

void dumbbellsRaise(Scene d, Joints j, double u, double t) {
  for (var i = 0; i < 2; i++) {
    _dumbbell(d, j.grip[i], V3(j.forearm[i].z * .2 + .01, 0, 1).unit);
  }
}

void barbell(Scene d, Joints j, double u, double t) => _barbell(d, j.midGrip);

void cablePushdown(Scene d, Joints j, double u, double t) {
  _tower(d, .72, 2.15, u * .35);
  final g = j.midGrip;
  d.box(const V3(0, 2.12, .56), const V3(.03, .03, .19), Tint.frame);
  d.cyl(const V3(-.02, 2.03, .38), const V3(.02, 2.03, .38), .05, Tint.steel);
  d.cyl(const V3(0, 2.0, .36), g, .007, Tint.pad);
  d.cap(g + const V3(-.2, 0, 0), g + const V3(.2, 0, 0), .017, Tint.steel);
}

void latPulldown(Scene d, Joints j, double u, double t) {
  _tower(d, .78, 2.2, u * .4);
  d.box(const V3(0, .42, -.02), const V3(.17, .04, .19), Tint.pad);
  d.box(const V3(0, .2, -.02), const V3(.035, .2, .035), Tint.frame);
  d.box(const V3(0, .05, .36), const V3(.035, .03, .42), Tint.frame);
  d.cap(const V3(-.2, .76, .30), const V3(.2, .76, .30), .055, Tint.pad);
  d.box(const V3(0, .42, .36), const V3(.03, .36, .025), Tint.frame);
  d.box(const V3(0, 2.17, .44), const V3(.03, .03, .36), Tint.frame);
  final g = j.midGrip;
  d.cyl(const V3(-.02, 2.09, .12), const V3(.02, 2.09, .12), .05, Tint.steel);
  d.cyl(const V3(0, 2.05, .10), g, .007, Tint.pad);
  d.cap(g + const V3(-.42, 0, 0), g + const V3(.42, 0, 0), .016, Tint.steel);
  for (final s in _sides) {
    d.cap(g + V3(s * .42, 0, 0), g + V3(s * .56, -.06, 0), .018, Tint.pad);
  }
}

void cableRow(Scene d, Joints j, double u, double t) {
  _tower(d, 1.22, 1.30, u * .4);
  d.box(const V3(0, .31, -.1), const V3(.17, .035, .24), Tint.pad);
  d.box(const V3(0, .17, .35), const V3(.04, .035, .75), Tint.frame);
  d.box(const V3(0, .10, -.25), const V3(.04, .10, .04), Tint.frame);
  d.box(const V3(0, .03, -.25), const V3(.24, .025, .035), Tint.frame);
  for (final s in _sides) {
    d.box(V3(s * .15, .33, .80), const V3(.09, .15, .012), Tint.plate, -30);
  }
  final g = j.midGrip;
  d.cyl(const V3(-.02, .74, 1.12), const V3(.02, .74, 1.12), .05, Tint.steel);
  d.cyl(const V3(0, .76, 1.09), g, .007, Tint.pad);
  for (final s in _sides) {
    d.cap(g + V3(s * .05, -.05, 0), g + V3(s * .05, .06, 0), .016, Tint.pad);
  }
  d.cap(g + const V3(-.05, 0, .05), g + const V3(.05, 0, .05), .012,
      Tint.steel);
}

void squatRack(Scene d, Joints j, double u, double t) {
  for (final s in _sides) {
    d.box(V3(s * .60, .92, .42), const V3(.032, .92, .035), Tint.frame);
    d.box(V3(s * .60, .03, .28), const V3(.04, .03, .42), Tint.frame);
    d.box(V3(s * .60, 1.32, .36), const V3(.022, .045, .05), Tint.steel);
    d.box(V3(s * .60, .50, .22), const V3(.02, .02, .24), Tint.steel);
  }
  d.box(const V3(0, 1.80, .42), const V3(.60, .03, .03), Tint.frame);
  _barbell(d, j.neck.plus(j.u, -.02).plus(j.f, -.105));
}

void legPress(Scene d, Joints j, double u, double t) {
  d.box(_q(.60, -.49), const V3(.19, .035, .36), Tint.pad, 42);
  d.box(_q(.29, -.12), const V3(.19, .035, .19), Tint.pad, -12);
  final c = (j.foot[0] + j.foot[1]) * .5, n = const V3(0, .72, .70).unit;
  final p = c.plus(n, .10) + const V3(0, .72 * .07, -.70 * .07);
  d.box(p, const V3(.33, .022, .24), Tint.plate, -45);
  d.box(p.plus(n, .05), const V3(.10, .04, .18), Tint.frame, -45);
  for (final s in _sides) {
    final x = s * .38;
    d.cap(V3(x, .12, .02), V3(x, 1.14, 1.02), .026, Tint.steel);
    d.cap(V3(x, 1.14, 1.02), V3(x, .05, 1.02), .026, Tint.frame);
    d.cap(V3(x, .05, 1.03), V3(x, .05, -.62), .03, Tint.frame);
    d.cap(V3(x, .38, -.03), V3(x, .05, -.03), .02, Tint.frame);
    d.cap(V3(s * .31, .38, -.03), V3(s * .31, .38, .12), .018, Tint.pad);
    d.cap(V3(x, .38, -.03), V3(s * .31, .38, -.03), .014, Tint.frame);
    final k = p + V3(x, 0, 0), a = k.plus(n, .16);
    d.cap(p + V3(s * .35, -.10, .12), p + V3(x, -.29, .26), .024, Tint.frame);
    d.box(p + V3(x, -.29, .26), const V3(.042, .042, .075), Tint.plate, -45);
    d.cyl(a + V3(s * .03, 0, 0), a + V3(s * .17, 0, 0), .012, Tint.steel);
    d.cap(k, a, .022, Tint.frame);
    d.cyl(a + V3(s * .05, 0, 0), a + V3(s * .09, 0, 0), .155, Tint.plate);
    d.cyl(a + V3(s * .10, 0, 0), a + V3(s * .13, 0, 0), .125, Tint.plate);
  }
  void across(double y, double z, double r) =>
      d.cap(V3(-.38, y, z), V3(.38, y, z), r, Tint.frame);
  across(1.14, 1.02, .026);
  across(.05, -.62, .03);
  across(.05, 1.03, .03);
  d.cap(_q(.05, -.62), _q(.78, -.70), .03, Tint.frame);
  d.cap(_q(.05, -.1), _q(.26, -.13), .03, Tint.frame);
}

void legExtension(Scene d, Joints j, double u, double t) {
  d.box(_q(.47, .08), const V3(.19, .04, .23), Tint.pad);
  d.box(_q(.84, -.31), const V3(.17, .33, .035), Tint.pad, -10);
  d.box(_q(.24, -.02), const V3(.05, .21, .06), Tint.frame);
  d.box(_q(.03, -.02), const V3(.05, .03, .50), Tint.frame);
  for (final z in const [-.5, .42]) {
    d.box(_q(.03, z), const V3(.27, .03, .035), Tint.frame);
  }
  d.cap(_q(.30, -.05), _q(.62, -.36), .03, Tint.frame);
  const k = V3(.26, .56, .33);
  final a = j.foot[0], e = V3(.26, a.y, a.z);
  final off = (e - k).cross(V3.right).unit;
  final r = e
      .plus(off, (off.z + off.y).sign * .09)
      .plus((k - e).unit, .06);
  d.cap(k, r, .022, Tint.steel);
  d.cyl(V3(.22, k.y, k.z), V3(.31, k.y, k.z), .07, Tint.plate);
  d.cap(k, const V3(.06, .44, .12), .026, Tint.frame);
  d.cap(V3(-.18, r.y, r.z), V3(.20, r.y, r.z), .045, Tint.pad);
  for (final s in _sides) {
    d.cap(V3(s * .27, .46, -.06), V3(s * .27, .46, .12), .018, Tint.pad);
  }
  d.box(_q(1.22, -.52), const V3(.14, .03, .045), Tint.frame);
  _stack(d, -.52, (a.y - .2) * .7, 1.2);
}

void chair(Scene d, Joints j, double u, double t) {
  d.box(_q(.42, -.16), const V3(.21, .022, .21), Tint.pad);
  d.box(_q(.78, -.39), const V3(.20, .13, .018), Tint.pad, -6);
  for (final q in _sides) {
    d.cap(V3(q * .19, .02, .03), V3(q * .19, .41, .02), .016, Tint.steel);
    d.cap(V3(q * .19, .02, -.40), V3(q * .19, .90, -.40), .016, Tint.steel);
  }
}

void heightRuler(Scene d, Joints j, double u, double t) {
  final h = d.tall / 100;
  d.box(const V3(.50, 1.10, -.16), const V3(.035, 1.10, .012), Tint.frame);
  d.box(const V3(.50, .015, -.10), const V3(.16, .015, .16), Tint.frame);
  for (var i = 1; i <= 21; i++) {
    final minor = i % 5 != 0;
    d.box(V3(.50 - (minor ? .012 : 0), i * .1, -.145),
        V3(minor ? .018 : .033, .004, .004), const V3(.86, .88, .90));
  }
  d.box(V3(.26, h + .012, -.05), const V3(.27, .010, .09), Tint.hot);
  d.box(V3(.50, h + .012, -.14), const V3(.05, .032, .025), Tint.hot);
}

void _mat(Scene d, double from, double to, double halfWidth) => d.box(
    _q(.006, (from + to) / 2),
    V3(halfWidth, .006, (to - from) / 2),
    Tint.mat);

/// Mat along the direction the figure faces.
void mat(Scene d, Joints j, double u, double t) => _mat(d, -.95, .85, .32);

/// Mat across, for wide standing poses.
void wideMat(Scene d, Joints j, double u, double t) =>
    d.box(_q(.006, 0), const V3(.92, .006, .32), Tint.mat);

/// Mat for poses that lie or reach further back.
void longMat(Scene d, Joints j, double u, double t) => _mat(d, -1.12, .72, .32);

/// Mat for poses that stay on one spot.
void shortMat(Scene d, Joints j, double u, double t) => _mat(d, -.62, .56, .32);
