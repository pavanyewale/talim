import 'dart:math' as math;

import 'scene.dart';
import 'vec.dart';

/// Named pose values. Numbers are one-element lists. Side values are for the
/// left side with x pointing outward; a key ending in `2` overrides the right.
///
/// P pelvis, l hip pitch, c chest pitch, n neck, r / r1 chest / hip side lean,
/// tw chest twist, hy head turn, H hand, E elbow direction, F foot, K knee
/// direction, T toe direction, rel hand placed relative to the chest.
typedef Pose = Map<String, List<double>>;

const Pose restPose = {
  'P': [0, .972, 0],
  'l': [3],
  'n': [0],
  'r': [0],
  'r1': [0],
  'tw': [0],
  'hy': [0],
  'H': [.25, .84, .05],
  'E': [.35, -.1, -1],
  'F': [.12, .09, 0],
  'K': [.12, 0, 1],
  'T': [.2, 0, 1],
};

/// Blends start [a], optional middle [m] and end [b] at [u] from 0 to 1.
Pose blendPose(Pose a, Pose b, Pose? m, double u) {
  final from = {...restPose, ...a};
  final to = {...from, ...b};
  final out = <String, List<double>>{};
  for (final k in to.keys) {
    final p = from[k] ??
        (k == 'c' ? from['l'] : from[k.replaceAll('2', '')]) ??
        to[k]!;
    final q = to[k]!, mid = m?[k];
    out[k] = [
      for (var i = 0; i < q.length; i++)
        mid == null
            ? p[i] + (q[i] - p[i]) * u
            : p[i] * (1 - u) * (1 - 2 * u) +
                mid[i] * 4 * u * (1 - u) +
                q[i] * u * (2 * u - 1)
    ];
  }
  return out;
}

/// Joint positions and directions after solving the arms and legs.
class Joints {
  late V3 pelvis, waist, neck, head;
  late V3 x1, u1, f1; // hips
  late V3 x, u, f; // chest
  late V3 headUp, headFront, headSide;
  final List<V3> shoulder = [], elbow = [], hand = [], grip = [];
  final List<V3> forearm = [], elbowDir = [];
  final List<V3> hip = [], knee = [], foot = [], kneeDir = [], toe = [];

  V3 get midGrip => (grip[0] + grip[1]) * .5;
}

(V3, V3, V3) _reach(V3 from, V3 to, double l1, double l2, V3 pole) {
  final d = (to - from).unit;
  final len = (to - from)
      .length
      .clamp((l1 - l2).abs() + .02, l1 + l2 - .004)
      .toDouble();
  final x = (l1 * l1 - l2 * l2 + len * len) / (2 * len);
  final h = math.sqrt(math.max(l1 * l1 - x * x, 0));
  final p = pole.plus(d, -pole.dot(d)).unit;
  return (from.plus(d, x).plus(p, h), from.plus(d, len), p);
}

Joints solvePose(Pose o, {required bool female}) {
  double n(String k) => o[k]![0];
  final l = n('l'), c = o['c']?[0] ?? l, neck = n('n');
  final roll = n('r'), hipRoll = n('r1'), twist = n('tw'), look = n('hy');
  final j = Joints()..pelvis = V3.of(o['P']!);

  j.f1 = frontAt(l);
  j.u1 = upAt(l).rotate(j.f1, -hipRoll);
  j.x1 = V3.right.rotate(j.f1, -hipRoll);

  final f0 = frontAt(c), u = upAt(c).rotate(f0, -roll);
  V3 chest(V3 v) => v.rotate(f0, -roll).rotate(u, twist);
  j.u = u;
  j.f = chest(f0);
  j.x = chest(V3.right);

  j.waist = j.pelvis.plus(j.u1, .22);
  j.neck = j.waist.plus(j.u, .30);
  j.headUp = chest(upAt(c + neck));
  j.headFront = chest(frontAt(c + neck)).rotate(j.headUp, look);
  j.headSide = j.headUp.cross(j.headFront);
  j.head = j.neck
      .plus(chest(upAt(c + neck * .6)), .195)
      .plus(j.headFront, .018);

  for (var i = 0; i < 2; i++) {
    final s = i == 0 ? 1.0 : -1.0;
    V3 g(String k) {
      final v = (i == 1 ? o['${k}2'] : null) ?? o[k]!;
      return V3(v[0] * s, v[1], v[2]);
    }

    final sh = j.neck.plus(j.u, -.055).plus(j.x, s * (female ? .158 : .18));
    final rel = (i == 1 ? o['rel2'] : null) ?? o['rel'];
    final target = rel == null
        ? g('H')
        : j.neck
            .plus(j.x, rel[0] * s)
            .plus(j.u, rel[1] - .30)
            .plus(j.f, rel[2]);
    final (el, hand, elDir) = _reach(sh, target, .29, .265, g('E'));
    final fore = (hand - el).unit;
    j.shoulder.add(sh);
    j.elbow.add(el);
    j.hand.add(hand);
    j.elbowDir.add(elDir);
    j.forearm.add(fore);
    j.grip.add(hand.plus(fore, .055));

    final hip = j.pelvis.plus(j.x1, s * .095).plus(j.u1, -.03);
    final (kn, foot, knDir) = _reach(hip, g('F'), .44, .43, g('K'));
    j.hip.add(hip);
    j.knee.add(kn);
    j.foot.add(foot);
    j.kneeDir.add(knDir);
    j.toe.add(g('T').unit);
  }
  return j;
}

/// Adds the person to [d]. Muscles in [muscles] are drawn in orange.
void drawBody(Scene d, Joints j, Set<String> muscles,
    {required bool female, bool barefoot = false}) {
  V3 on(String k) => muscles.contains(k) ? Tint.hot : Tint.body;
  V3 top(String k) => muscles.contains(k)
      ? Tint.hot
      : female
          ? Tint.dark
          : Tint.body;
  final q0 = female ? .89 : 1.0;
  final x = j.x, u = j.u, f = j.f, x1 = j.x1, u1 = j.u1, f1 = j.f1;
  V3 onChest(V3 o, double a, double b, double c) =>
      o.plus(x, a).plus(u, b).plus(f, c);
  V3 onHips(V3 o, double a, double b, double c) =>
      o.plus(x1, a).plus(u1, b).plus(f1, c);

  // Torso and hips.
  d.flat(onHips(j.pelvis, 0, -.01, 0), j.waist.plus(u, .05), x1, u1, f1,
      female ? .142 : .150, female ? .120 : .138, .72, Tint.body);
  d.flat(j.waist.plus(u, .06), j.neck.plus(u, -.13), x, u, f,
      female ? .126 : .150, female ? .146 : .168, .66, top(''));
  d.flat(onHips(j.pelvis, 0, -.045, 0), onHips(j.pelvis, 0, .045, 0), x1, u1,
      f1, female ? .166 : .158, female ? .150 : .152, .76, Tint.dark);
  for (final s in const [-1.0, 1.0]) {
    d.ell(
        onChest(j.neck, s * .074, -.128, .076),
        x.plus(f, -.30 * s).unit,
        u,
        f,
        female ? const V3(.078, .062, .040) : const V3(.088, .064, .036),
        top('chest'));
    d.ell(
        onChest(j.neck, s * .112, -.21, -.035),
        x,
        u.plus(x, s * .22).unit,
        f,
        female ? const V3(.052, .140, .070) : const V3(.066, .150, .078),
        top('back'));
    d.ell(
        onChest(j.neck, s * .062, -.09, -.078),
        x,
        u,
        f,
        female ? const V3(.074, .100, .040) : const V3(.082, .105, .045),
        top('back'));
    for (var i = 0; i < 3 && (!female || muscles.contains('abs')); i++) {
      d.ell(
          onChest(j.waist, s * .036, .085 - i * .072, i == 0 ? .093 : .081),
          x,
          i < 2 ? u : u1,
          i < 2 ? f : f1,
          const V3(.040, .040, .020),
          on('abs'));
    }
    d.ell(onHips(j.pelvis, s * .074, -.045, -.075), x1, u1, f1,
        const V3(.082, .085, .066),
        muscles.contains('glutes') ? Tint.hot : Tint.dark);
  }

  // Neck and head.
  final hu = j.headUp, hf = j.headFront, hx = j.headSide;
  d.cap(j.neck.plus(u, -.05), j.head.plus(hu, -.06), female ? .046 : .054,
      Tint.joint);
  d.cap(j.neck.plus(u, -.045).plus(x, -.12),
      j.neck.plus(u, -.045).plus(x, .12), .05, Tint.body);
  d.ell(j.head.plus(hu, .012), hx, hu, hf, const V3(.077, .104, .092),
      Tint.body);
  d.ell(j.head.plus(hu, -.055).plus(hf, .022), hx, hu, hf,
      V3(female ? .050 : .056, .058, .066), Tint.body);
  if (female) {
    d.ell(j.head.plus(hu, .026).plus(hf, -.020), hx, hu, hf,
        const V3(.084, .101, .090), Tint.hair);
    final bun = j.head.plus(hu, .045).plus(hf, -.105);
    d.ell(bun, hx, hu, hf, const V3(.034, .034, .034), Tint.hair);
    var end = bun.plus(hf, -.055) + const V3(0, -.17, 0);
    if (end.y < .03) {
      final e = bun.plus(hu, .15);
      end = V3(e.x, math.max(.03, bun.y - .06), e.z);
    }
    d.cap(bun, end, .030, Tint.hair, .012);
  }

  for (var i = 0; i < 2; i++) {
    // Arm.
    final s = j.shoulder[i], e = j.elbow[i], w = j.hand[i];
    final ud = (e - s).unit, fd = j.forearm[i], pole = j.elbowDir[i];
    d.ell(s.plus(ud, .018), ud.cross(pole).unit, ud, pole,
        V3(.069 * q0, .088 * q0, .069 * q0), on('shoulders'));
    d.cap(s, e, .050 * q0, Tint.body, .041 * q0);
    final flex = -pole, side = ud.cross(flex).unit;
    d.ell(s.plus(ud, .165).plus(flex, .019), side, ud, flex,
        V3(.040 * q0, .088, .036 * q0), on('biceps'));
    d.ell(s.plus(ud, .150).plus(flex, -.020), side, ud, flex,
        V3(.042 * q0, .098, .037 * q0), on('triceps'));
    d.ell(e, side, ud, flex, V3(.042 * q0, .042 * q0, .042 * q0), Tint.joint);
    d.cap(e.plus(fd, .05), w, .045 * q0, Tint.body, .029 * q0);
    d.cap(w.plus(fd, .02), w.plus(fd, .07), .037, Tint.joint, .034);

    // Leg.
    final h = j.hip[i], k = j.knee[i], a = j.foot[i], kd = j.kneeDir[i];
    final td = (k - h).unit, sh = (a - k).unit;
    final q = kd.plus(td, -kd.dot(td)).unit, qs = td.cross(q).unit;
    final c = kd.plus(sh, -kd.dot(sh)).unit;
    d.cap(h, k, .084, Tint.body, .054);
    d.cap(h.plus(td, -.005), h.plus(td, .135), .096, Tint.dark, .092);
    d.ell(h.plus(td, .25).plus(q, .026), qs, td, q,
        const V3(.066, .165, .052), on('quads'));
    d.ell(h.plus(td, .25).plus(q, -.026), qs, td, q,
        const V3(.058, .150, .050), on('hams'));
    d.ell(k, qs, td, q, const V3(.055, .055, .055), Tint.joint);
    d.cap(k.plus(sh, .05), a, .049, Tint.body, .034);
    d.ell(k.plus(sh, .135).plus(c, -.022), sh.cross(c).unit, sh, c,
        const V3(.046, .105, .040), on('calves'));

    // Foot.
    final t = j.toe[i];
    final sole = (-sh).plus(t, sh.dot(t)).unit;
    final b = a.plus(sole, -.048);
    final skin = barefoot ? Tint.joint : Tint.shoe;
    if (!barefoot) d.cap(a, a.plus(sh, -.04), .040, Tint.shoe);
    d.flat(b.plus(t, -.045), b.plus(t, .145), sole.cross(t).unit, t, sole,
        barefoot ? .040 : .046, barefoot ? .037 : .043, .85, skin);
  }
}
