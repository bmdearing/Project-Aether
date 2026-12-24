"""Hair for facet_kit figures, built the way WC3 heroes are (Jaina, Arthas, Uther): an opaque,
faceted hair mass of a few dozen big triangles standing well off the scalp, with the strands
painted on (dark grooves, bright clumps, a sheen band), never alpha cards.

The mass is shells (HairBuilder.shell): continuous surfaces along columns over the scalp (combed
off a part, swept back, or gathered to a tie), hanging below the head with gravity and collision
against the head, shoulders and back. Alternate columns are raised, longer lock spines, so the
facets read as clumps and the lower edge is pointed. A fitted cap under them means gaps never show
skin. Braids, buns, ties, tails and mohawk crests are tapered prisms (locks). Beards are a shell
over the jaw plus moustache locks. Everything is one atlas gear part painted as hair.

    objs = add_hair(ch, fig, atlas, "mane", beard="goatee", colour="hair_blond")   # before atlas.paint

Styles: HAIR_STYLES (scalp) and BEARD_STYLES (jaw). A mohawk wants the head painted bald:
Figure(..., head_look=dict(hair_style="bald")).
Loaded by facet_kit.py, after facet_gear.py (uses Surface, armour) and facet_paint.py (_srgb).
"""
import math
import random
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

# the head's painted hairline (A = degrees from the front, height = fraction of the head above the chin)
HAIRLINE = ([0, 40, 70, 88, 100, 130, 180], [0.74, 0.73, 0.62, 0.46, 0.52, 0.22, 0.12])
DOWN = Vector((0, 0, -1))


class HeadFrame:
    """The figure's head as a hair scalp: points by (A, h), and collision against head and torso."""

    def __init__(self, fig):
        self.H, self.chin, self.yc = fig.head_H, fig.head_chin, fig.head_yc
        m = fig.m
        head, body = [], []
        for f, t in zip(m.faces, m.ftag):
            tris = [(f[0], f[k], f[k + 1]) for k in range(1, len(f) - 1)]
            if t in ("head", "neck"):
                head += tris
            if t in ("head", "neck", "torso"):
                body += tris
        co = [tuple(p) for p in m.co]
        self.bvh_head = BVHTree.FromPolygons(co, head)
        self.bvh = BVHTree.FromPolygons(co, body)
        self.centre = Vector((0.0, self.yc, self.chin + 0.5 * self.H))

    def ray(self, A, h):
        """Origin and outward direction for head coordinates (A degrees, h fraction of H)."""
        a = math.radians(A)
        if h <= 0.5:
            return Vector((0, self.yc, self.chin + h * self.H)), Vector((math.sin(a), -math.cos(a), 0))
        phi = (h - 0.5) / 0.5 * math.pi / 2
        return self.centre, Vector((math.sin(a) * math.cos(phi), -math.cos(a) * math.cos(phi), math.sin(phi)))

    def surface(self, A, h):
        c, d = self.ray(A, h)
        hit = self.bvh_head.ray_cast(c + d * 2 * self.H, -d, 4 * self.H)
        if hit[0] is None:
            return c + d * 0.5 * self.H, d
        n = hit[1] if hit[1].dot(d) > 0 else -hit[1]
        return hit[0], n.normalized()

    def hairline(self, A):
        return float(np.interp(abs(A), *HAIRLINE))

    def normal_at(self, p):
        loc, n, _i, _d = self.bvh.find_nearest(p)
        if loc is None:
            return (p - self.centre).normalized()
        out = p - loc
        if n.dot(p - self.centre) < 0 and p.z > self.chin:
            n = -n
        return n if out.length < 1e-6 or n.dot(out) >= 0 else -n

    def push_out(self, p, clear, hug=False):
        """Keep p at least `clear` outside the head/torso. hug: above the head's equator also pull
        it back down to `clear`, so a lock follows the scalp instead of leaving it on a tangent."""
        loc, n, _i, _d = self.bvh.find_nearest(p)
        if loc is None:
            return p
        if n.dot(p - self.centre) < 0 and loc.z > self.chin:
            n = -n  # winding-independent: on the head, outward is away from its centre
        if loc.z <= self.chin and n.dot(Vector((p.x, p.y - self.yc, 0))) < 0:
            n = -n  # on the torso, outward is away from the body axis
        depth = (p - loc).dot(n)
        if depth < clear or (hug and p.z > self.centre.z - 0.1 * self.H and loc.z > self.chin):
            p = p + n * (clear - depth)
        return p


def _weights(fr, p):
    """Head on the head, blending into the upper spine as a lock falls past the chin."""
    f = min(1.0, max(0.0, (fr.chin + 0.02 - p.z) / 0.22))
    if f <= 0:
        return {"Head": 1.0}
    if p.z < fr.chin - 0.3:
        g = min(1.0, (fr.chin - 0.3 - p.z) / 0.2)
        return {"spine_03": 1.0 - 0.5 * g, "spine_02": 0.5 * g}
    return {"Head": 1.0 - f, "neck_01": 0.3 * f * (1 - f), "spine_03": f}


def grow(fr, root, normal, d0, length, clear, droop=0.6, curl=0.0, segs=None, lift=0.0, pull=None, hug=True,
         tip_lift=0.0):
    """Guide points of one lock. d0: start direction (projected onto the scalp); droop: how much
    gravity takes over by the tip; curl: radians the lock turns about its side axis per unit length
    (positive curls under, toward the head); pull: point the lock is drawn toward (ponytail tie);
    hug: follow the scalp while above the head's equator; tip_lift: the tip stands off the head (crops)."""
    segs = segs or max(2, min(6, int(round(length / 0.04))))
    step = length / segs
    d = d0 - normal * d0.dot(normal)
    d = d.normalized() if d.length > 1e-6 else DOWN.copy()
    p = root + normal * (clear * 0.6 + lift)
    pts = [root - normal * 0.006, p.copy()]
    for i in range(segs):
        u = (i + 1) / segs
        if pull is not None:
            to = pull - p
            if to.length > 1e-4:
                d = (d * 0.4 + to.normalized() * 0.6).normalized()
        g = droop * u
        d = (d * (1 - g) + DOWN * g).normalized()
        if curl:
            n = fr.normal_at(p)
            side = d.cross(n)
            if side.length > 1e-6:
                d = (Matrix.Rotation(-curl * step, 3, side.normalized()) @ d).normalized()
        q = fr.push_out(p + d * step, clear + (tip_lift if i == segs - 1 else 0.0), hug)
        d = (q - p).normalized() if (q - p).length > 1e-6 else d
        p = q
        pts.append(p.copy())
    return pts


class HairBuilder:
    def __init__(self, fig, seed=3):
        self.fig, self.fr = fig, HeadFrame(fig)
        self.s = None
        self.rng = random.Random(seed)

    def surface(self):
        if self.s is None:
            self.s = Surface()  # noqa: F821 (facet_gear, same exec namespace)
        return self.s

    def lock(self, pts, width, thick, flat=0.3, taper=3.0):
        """Prism along pts: left edge, raised spine, right edge; one tip vertex. flat > 0 flattens
        the spine into a ribbon (bangs, braids)."""
        fr, s = self.fr, self.surface()
        n = len(pts)
        sec = []
        for i, p in enumerate(pts[:-1]):
            u = i / (n - 1)
            d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
            out = fr.normal_at(p) if i else fr.normal_at(pts[1])
            side = d.cross(out)
            if side.length < 1e-6:
                side = d.cross(Vector((0, 1, 0)))
            side.normalize()
            out = side.cross(d).normalized()
            prof = (1 - u ** taper) * (0.85 + 0.35 * math.sin(math.pi * min(1.0, u * 1.6)))
            w, t = width * prof, thick * prof * (1 - flat)
            w = max(w, 0.004)
            wgt = _weights(fr, p)
            L = s.v(p - side * w * 0.5, wgt, (0.0, u))
            S = s.v(p + out * max(t, 0.002), wgt, (0.5, u))
            R = s.v(p + side * w * 0.5, wgt, (1.0, u))
            sec.append((L, S, R, p))
        tip = s.v(pts[-1], _weights(fr, pts[-1]), (0.5, 1.0))
        for (L0, S0, R0, c0), (L1, S1, R1, c1) in zip(sec, sec[1:]):
            mid = (c0 + c1) / 2
            for a0, a1, b1, b0 in ((L0, S0, S1, L1), (S0, R0, R1, S1), (R0, L0, L1, R1)):
                ctr = (s.co[a0] + s.co[a1] + s.co[b1] + s.co[b0]) / 4
                s.f((a0, a1, b1, b0), ctr - mid)
        L, S, R, c = sec[-1]
        for a, b in ((L, S), (S, R), (R, L)):
            ctr = (s.co[a] + s.co[b] + s.co[tip]) / 3
            s.f((a, b, tip), ctr - c)

    def cap(self, thick=0.01, cols=16, rows=4, jag=0.0, top=0.96, line_off=0.0):
        """Fitted shell over the scalp inside the hairline (short hair, and the base under locks so
        no gaps show). jag (fraction of H): every other hairline vertex drops, a pointed edge.
        Painted like a shell (one clump per column pair); cols must be even."""
        fr, s = self.fr, self.surface()
        grid = []
        for r in range(rows + 1):
            f = r / rows
            row = []
            for c in range(cols):
                A = -180.0 + 360.0 * c / cols
                line = fr.hairline(A) + line_off
                h = line + (top - line) * f
                if r == 0 and jag and c % 2:
                    h -= jag
                p, n = fr.surface(A, h)
                q = p + n * thick * (0.45 + 0.55 * min(1.0, f * 2))
                row.append(s.v(q, {"Head": 1.0}, (1.0 - abs(A) / 180.0, 0.35 + 0.55 * f)))
            grid.append(row)
        p, n = fr.surface(0.0, 1.0)
        pole = s.v(p + n * thick, {"Head": 1.0}, (0.5, 0.9))
        # painted like a shell: one clump per column pair, t from the crown (0) to the hairline
        for r, (a, b_) in enumerate(zip(grid, grid[1:])):
            t0, t1 = 0.35 * (1 - r / rows), 0.35 * (1 - (r + 1) / rows)
            for c in range(cols):
                c2 = (c + 1) % cols
                mid = (s.co[a[c]] + s.co[b_[c2]]) / 2
                s0, s1 = (0.0, 0.5) if c % 2 == 0 else (0.5, 1.0)
                s.f((a[c], a[c2], b_[c2], b_[c]), mid - fr.centre, st=((s0, t0), (s1, t0), (s1, t1), (s0, t1)))
        for c in range(cols):
            c2 = (c + 1) % cols
            s0, s1 = (0.0, 0.5) if c % 2 == 0 else (0.5, 1.0)
            s.f((grid[-1][c], grid[-1][c2], pole), s.co[pole] - fr.centre, st=((s0, 0.0), (s1, 0.0), (0.5, 0.0)))

    # --- helpers for styles -----------------------------------------------------------------
    def root(self, A, h):
        return self.fr.surface(A, h)

    def jit(self, x, k=0.15):
        return x * (1 + self.rng.uniform(-k, k))

    # --- paths over the scalp -----------------------------------------------------------------------
    def head_dir(self, A, h):
        p, _n = self.fr.surface(A, h)
        return (p - self.fr.centre).normalized()

    def on_scalp(self, d, off):
        fr = self.fr
        # outward from the head centre: the first hit is the scalp (inward from far away, a ray
        # aimed low at the nape lands on the neck flare instead)
        hit = fr.bvh_head.ray_cast(fr.centre, d, 2 * fr.H)
        if hit[0] is None:
            hit = fr.bvh_head.ray_cast(fr.centre + d * 2 * fr.H, -d, 4 * fr.H)
        if hit[0] is None:
            return fr.centre + d * (0.5 * fr.H + off), d
        n = hit[1] if hit[1].dot(d) > 0 else -hit[1]
        return hit[0] + n * off, n

    @staticmethod
    def arc(d0, d1, f, up=0.8):
        """Direction f of the way from d0 to d1 over the top of the head (never under the chin)."""
        mid = (d0 + d1 + Vector((0, 0, up))).normalized()
        return d0.slerp(mid, 2 * f) if f < 0.5 else mid.slerp(d1, 2 * f - 1)

    def hang(self, pts, length, clear, droop=0.9, curl=0.0, segs=None):
        """Continue a path off the head: gravity takes over, collision with the shoulders and back."""
        fr = self.fr
        if length <= 0.005:
            return list(pts)
        segs = segs or max(2, min(6, int(round(length / 0.05))))
        step = length / segs
        p = pts[-1]
        d = (pts[-1] - pts[-2]).normalized()
        out = list(pts)
        for i in range(segs):
            g = droop * (i + 1) / segs
            d = (d * (1 - g) + DOWN * g).normalized()
            if curl:
                side = d.cross(fr.normal_at(p))
                if side.length > 1e-6:
                    d = (Matrix.Rotation(-curl * step, 3, side.normalized()) @ d).normalized()
            q = fr.push_out(p + d * step, clear)
            d = (q - p).normalized() if (q - p).length > 1e-6 else d
            p = q
            out.append(p.copy())
        return out

    def part_cols(self, n, end_h, hang, part=0.0, side=1, stagger=0.0):
        """Columns combed off a part line, one side of the head (side=+1 left, -1 right).
        end_h(A) -> where each column leaves the scalp; hang(A, end point) -> length below that."""
        front, back = self.head_dir(part, 0.8), self.head_dir(180.0, 0.82)
        cols = []
        for k in range(n):
            A = side * (8.0 + (180.0 - 8.0) * min(1.0, (k + stagger) / (n - 1)))  # both sides meet at the back
            d0 = front.slerp(back, abs(A) / 180.0)
            d1 = self.head_dir(A, end_h(A))
            p, _n = self.on_scalp(d1, 0.0)
            cols.append((d0, d1, hang(A, p)))
        return cols

    def swept_cols(self, n, hang, spread=80.0, stagger=0.0, end=0.03):
        """Columns combed straight back: from the front hairline over the top toward the nape
        (`end` above the back hairline)."""
        cols = []
        for k in range(n):
            t = -1.0 + 2.0 * min(1.0, (k + stagger) / (n - 1))
            A = t * spread
            d0 = self.head_dir(A, self.fr.hairline(A) + 0.02)
            Ab = math.copysign(180.0 - abs(A), A) if A else 180.0
            d1 = self.head_dir(Ab, self.fr.hairline(Ab) + end)
            p, _n = self.on_scalp(d1, 0.0)
            cols.append((d0, d1, hang(A, p)))
        return cols

    def gathered_cols(self, n, tie_dir, reach=0.95, stagger=0.0):
        """Columns pulled from the whole hairline toward a tie (ponytail, bun, topknot, braid)."""
        cols = []
        for k in range(n):
            A = -180.0 + 360.0 * (k + stagger) / n
            d0 = self.head_dir(A, self.fr.hairline(A) + 0.01)
            d1 = d0.slerp(tie_dir, reach) if (d0 - tie_dir).length > 1e-3 else tie_dir
            cols.append((d0, d1, 0.0))
        return cols

    # --- the hair mass ----------------------------------------------------------------------------------
    def shell(self, cols, thick, rows=5, droop=0.95, curl=0.0, closed=False, jag=0.3, ridge=0.6, segs=4,
              min_hang=0.015, arc_up=0.8, start_dir=None, inner=0.005, flare=0.0, sweep=None, bulge=0.0):
        """One continuous faceted mass over the columns, as WC3 heroes are built (a few dozen big
        opaque triangles, the strands painted on). Even columns are grooves, odd ones lock spines:
        spines stand ridge*thick further out and hang jag longer, so the facets read as clumps and
        the lower edge is pointed. Each groove-spine-groove pair spans the hair cell's s once, so the
        painted clumps line up with the geometry. Use an odd column count unless closed.
        arc_up: how far the scalp arcs bow over the top of the head; start_dir: the hang's first
        direction (default: carry on from the scalp); inner: depth of the inner layer; flare: how far
        the hanging part spreads away from the body axis by the tips (a curtain, not a wedge);
        sweep(A) -> extra offset of the column's tip (A in degrees from the front), ramped in the
        same way: turns face-framing locks forward over the collarbones; bulge: how far the hair
        puffs out just below the scalp (temples, cheeks) before it tucks in at the neck; a number or
        bulge(A)."""
        fr, s = self.fr, self.surface()
        paths = []
        for k, (d0, d1, L) in enumerate(cols):
            spine = k % 2 == 1
            off = thick * (1.0 + ridge * spine)
            # spines rise out of the part/crown gradually: no crest of points along the parting
            pts = [self.on_scalp(self.arc(d0, d1, i / rows, arc_up),
                                 thick * min(1.0, 0.45 + 2.5 * i / rows) * (1.0 + ridge * spine * min(1.0, 1.5 * i / rows)))[0]
                   for i in range(rows + 1)]
            L = max(L, min_hang) * (1.0 + jag if spine else 1.0 - 0.5 * jag)
            if start_dir is None:
                pts = pts[:-2] + self.hang(pts[-2:], self.jit(L, 0.06), off + 0.004, droop, curl, segs=segs)
            else:  # a made-up previous point sets the hang's first direction; it is dropped again
                seed = [pts[-1] - start_dir.normalized() * 0.01, pts[-1]]
                pts = pts[:-1] + self.hang(seed, self.jit(L, 0.06), off + 0.004, droop, curl, segs=segs)[1:]
            if flare or sweep or bulge:
                A = math.degrees(math.atan2(d1.x, -d1.y))
                extra = sweep(A) if sweep else Vector()
                below = 0.0
                for j in range(rows - 1, len(pts)):
                    if j > rows - 1:
                        below += (pts[j] - pts[j - 1]).length
                    f = (j - rows) / (len(pts) - 1 - rows) if j >= rows else 0.0
                    bg = bulge(A) if callable(bulge) else bulge
                    puff = bg * math.sin(math.pi * min(1.0, below / 0.2))  # peaks ~10 cm down
                    h = Vector((pts[j].x, pts[j].y - fr.yc, 0.0))
                    if h.length > 1e-6:
                        pts[j] = fr.push_out(pts[j] + h.normalized() * (flare * f + puff) + extra * f, off)
            paths.append(pts)
        n = len(paths)
        N = len(paths[0])
        # outer surface, and an inner one just under it (seen from inside the face frame and from
        # under the ends: the engine culls back faces)
        for back in (False, True):
            ids = []
            for pts in paths:
                row = []
                for p in pts:
                    q = p - fr.normal_at(p) * inner if back else p
                    row.append(s.v(q, _weights(fr, p)))
                ids.append(row)
            for k in range(n if closed else n - 1):
                a, b_ = ids[k], ids[(k + 1) % n]
                sa, sb = (0.0, 0.5) if k % 2 == 0 else (0.5, 1.0)
                for i in range(N - 1):
                    q = (a[i], b_[i], b_[i + 1], a[i + 1])
                    mid = sum((s.co[x] for x in q), Vector()) / 4
                    t0, t1 = i / (N - 1), (i + 1) / (N - 1)
                    out = fr.normal_at(mid) if mid.z < fr.chin else mid - fr.centre
                    s.f(q, -out if back else out, st=((sa, t0), (sb, t0), (sb, t1), (sa, t1)))
        return paths

    def tail(self, pts, width, thick, strands=3, spread=0.35):
        """A gathered tail (ponytail, topknot): a few opaque tapered locks side by side."""
        d = (pts[-1] - pts[0]).normalized()
        side = d.cross(Vector((0, 1, 0)))
        side = side.normalized() if side.length > 1e-6 else Vector((1, 0, 0))
        for j in range(strands):
            o = side * width * spread * (j - (strands - 1) / 2)
            self.lock([p + o * (1 - 0.6 * i / len(pts)) for i, p in enumerate(pts)], width, thick, flat=0.0,
                      taper=1.6)


# --- styles -------------------------------------------------------------------------------------------
# Everything is opaque and goes on the atlas as one gear part: a fitted cap, shells for the mass,
# locks for braids, buns, ties and tails.
def style_crop(b, thick=0.02):
    """Short hair combed back: the cap with a short ridged shell over it, a jagged edge at the nape."""
    b.cap(thick=thick * 0.6, jag=0.03)
    b.shell(b.swept_cols(13, lambda A, p: 0.0, end=0.1), thick, rows=6, droop=0.5, jag=0.6, min_hang=0.012)


def style_swept(b, thick=0.024, nape=0.08):
    """Combed straight back, the ends lying on the nape."""
    b.cap(thick=thick * 0.6)
    hang = lambda A, p: nape * (1 - 0.6 * (abs(A) / 80) ** 2)  # noqa: E731
    b.shell(b.swept_cols(13, hang), thick, rows=6, droop=0.6)


def style_mane(b, length_to=-1.3, thick=0.03):
    """Long hair swept back off the face, down the back and over the shoulders."""
    fr = b.fr
    target = fr.chin + length_to * fr.H
    hang = lambda A, p: max(0.05, p.z - target) * (1.0 - 0.25 * abs(A) / 80)  # noqa: E731
    b.cap(thick=thick * 0.6)
    b.shell(b.swept_cols(13, hang), thick, rows=6, droop=0.95, flare=0.04)


def style_long(b, length_to=-1.3, part=0.0, thick=0.016):
    """Long hair off a centre part, past the shoulders, framing the face."""
    fr = b.fr
    target = fr.chin + length_to * fr.H

    def end_h(A):
        return max(fr.hairline(A), 0.45) if abs(A) < 100 else fr.hairline(A) + 0.05

    def hang(A, p):  # short locks frame the face, the long mass falls behind the shoulders
        a = abs(A)
        if a < 40:
            return 0.0
        front = max(0.05, p.z - (fr.chin - (0.1 + 0.35 * min(1.0, (a - 40) / 30)) * fr.H))
        back = max(0.05, p.z - target)
        return front + (back - front) * min(1.0, max(0.0, (a - 70) / 40))

    def sweep(A):  # the face-framing locks lie a little forward of the shoulders
        f = max(0.0, 1.0 - abs(abs(A) - 55) / 35)
        return Vector((math.copysign(0.02, A), -0.02, 0.0)) * f
    b.cap(thick=thick * 0.6)
    for side in (1, -1):
        b.shell(b.part_cols(9, end_h, hang, part, side), thick, droop=0.95, flare=0.01, sweep=sweep,
                bulge=lambda A: 0.03 * min(1.0, max(0.0, (abs(A) - 50) / 40)))  # flat at the temples


def style_bob(b, length_to=0.1, thick=0.028):
    """Chin length, a fringe over the brow, the ends curled under."""
    fr = b.fr
    target = fr.chin + length_to * fr.H

    def end_h(A):
        a = abs(A)
        return 0.6 if a < 40 else (max(fr.hairline(A), 0.45) if a < 100 else fr.hairline(A) + 0.05)

    def hang(A, p):
        return 0.0 if abs(A) < 40 else max(0.03, p.z - target)
    b.cap(thick=thick * 0.6)
    for side in (1, -1):
        b.shell(b.part_cols(9, end_h, hang, 0.0, side), thick, droop=0.8, curl=7.0, jag=0.2)


def _gathered(b, A, h, thick=0.018):
    """Hair pulled back to a tie; returns the tie point and the outward direction there."""
    td = b.head_dir(A, h)
    b.cap(thick=thick * 0.6)
    b.shell(b.gathered_cols(14, td), thick, closed=True, droop=0.0, jag=0.0, ridge=0.5, min_hang=0.0)
    return b.on_scalp(td, thick + 0.012)


def _band(b, tie, n, r=0.02):
    """The tie: a short ring of opaque locks around the gather point."""
    for k in range(6):
        a = k / 6 * 2 * math.pi
        side = Vector((math.cos(a), 0, math.sin(a)))
        side = (side - n * side.dot(n)).normalized()
        b.lock([tie - n * 0.006 + side * r * 0.5, tie + n * 0.01 + side * r, tie + n * 0.02 + side * r * 0.6],
               0.028, 0.01, flat=0.2, taper=1.2)


def style_ponytail(b, length=0.42, h_tie=0.62):
    tie, n = _gathered(b, 180, h_tie)
    _band(b, tie, n)
    d = (n * 0.5 + DOWN).normalized()
    pts = b.hang([tie - d * 0.01, tie + n * 0.012], b.jit(length, 0.06), 0.022, droop=0.85)
    b.tail(pts[1:], 0.055, 0.04)


def style_braid(b, length=0.44, h_tie=0.55, beads=7):
    """Pulled back to the nape, then plaited: overlapping opaque lobes, a short tuft at the end."""
    tie, n = _gathered(b, 180, h_tie)
    _band(b, tie, n, r=0.018)
    d = (n * 0.4 + DOWN).normalized()
    pts = b.hang([tie - d * 0.01, tie + n * 0.01], length, 0.018, droop=0.95, segs=beads)
    for i, (p0, p1) in enumerate(zip(pts[1:], pts[2:])):
        d = p1 - p0
        side = d.cross(Vector((0, -1, 0))).normalized() * (1 if i % 2 else -1)
        w = 0.06 * (1 - 0.45 * i / beads)
        a = p0 - d * 0.25 - side * w * 0.3
        c = p1 + d * 0.2 + side * w * 0.3  # lobes overlap the next one: plaits, not a chain
        b.lock([a, (a + c) / 2 + side * 0.003, c], w, 0.028, flat=0.1, taper=1.4)
    end = pts[-1]
    b.tail([end + Vector((0, 0, 0.02)), end + DOWN * 0.04, end + DOWN * 0.08], 0.03, 0.02, strands=2)


def style_bun(b, h_tie=0.86, size=0.05):
    tie, n = _gathered(b, 180, h_tie)
    c = tie + n * size * 0.6
    rot = Matrix.Rotation(math.atan2(n.x, n.y), 3, "Z")
    for k in range(7):  # coiled: opaque locks wound around the bun centre
        a0 = k / 7 * 2 * math.pi
        ring = []
        for j in range(4):
            a = a0 + j * 0.9
            v = rot @ Vector((math.cos(a), 0, math.sin(a)))
            ring.append(c + v * size * (0.85 - 0.12 * j) + n * size * 0.25 * j)
        b.lock(ring, 0.05, 0.022, flat=0.2, taper=1.6)


def style_topknot(b, h_tie=0.98, tail=0.14):
    tie, n = _gathered(b, 180, h_tie)
    _band(b, tie, n, r=0.016)
    pts = [tie, tie + n * 0.05, tie + n * 0.07 + Vector((0, 0.04, 0)), tie + n * 0.04 + Vector((0, 0.09, -0.03)),
           tie + Vector((0, 0.11, -tail * 0.6))]
    b.tail(pts, 0.045, 0.035, strands=2)


def style_mohawk(b, height=0.1, width=40.0):
    """A crest of upright locks from the brow to the nape; pair with head_look hair_style="bald"."""
    fr = b.fr
    for k in range(9):
        t = k / 8
        h = 0.72 + (1.0 - 0.72) * min(1.0, t * 2.2) if t < 0.45 else 1.0 - (t - 0.45) / 0.55 * 0.7
        A = 0.0 if t < 0.45 else 180.0
        for side in (-1, 1):
            p, n = b.root(A + side * width * 0.25 * (1 if A == 0 else -1), h)
            d = n * 1.5 + Vector((0, 0.5 + 0.6 * t, 0))
            L = height * (0.7 + 0.6 * math.sin(math.pi * min(1, t * 1.3)))
            b.lock(grow(fr, p, n, d, b.jit(L), 0.006, droop=-0.1, segs=2, hug=False), 0.04, 0.016, flat=0.2,
                   taper=2.0)


HAIR_STYLES = {"crop": style_crop, "swept": style_swept, "bob": style_bob, "long": style_long, "mane": style_mane,
               "ponytail": style_ponytail, "braid": style_braid, "bun": style_bun, "topknot": style_topknot,
               "mohawk": style_mohawk}


# --- beards (a shell over the jaw, as Uther's) --------------------------------------------------------
def _beard(b, span, top, length, thick=0.014, forward=0.5, n=9, jag=0.35):
    """Columns from A=-span..span: down the face from top(A) to the chin line, then off the jaw
    forward and down. The mouth stays clear (top is low near A=0); the moustache is its own locks."""
    fr = b.fr
    cols = []
    for k in range(n):
        A = -span + 2 * span * k / (n - 1)
        h0 = top(A)
        d0 = (fr.surface(A, h0)[0] - fr.centre).normalized()
        d1 = (fr.surface(A, 0.0)[0] - fr.centre).normalized()
        cols.append((d0, d1, length * (1.15 - 0.5 * abs(A) / 90)))
    b.shell(cols, thick, rows=3, droop=0.55, jag=jag, ridge=0.5, segs=3, arc_up=0.0,
            start_dir=DOWN + Vector((0, -forward, 0)))


def _moustache(b, width=0.035, droop=0.05):
    fr = b.fr
    for side in (-1, 1):
        p0, n0 = fr.surface(4 * side, 0.3)
        p1, n1 = fr.surface(28 * side, 0.2)
        p2 = p1 + n1 * 0.006 + DOWN * droop + Vector((0.012 * side, -0.006, 0))
        b.lock([p0 + n0 * 0.004, (p0 + p1) / 2 + (n0 + n1).normalized() * 0.012, p1 + n1 * 0.01, p2], width, 0.016,
               flat=0.3, taper=2.2)


def beard_full(b, length=0.09):
    _beard(b, 85, lambda A: float(np.interp(abs(A), [0, 22, 45, 70, 85], [0.12, 0.14, 0.22, 0.34, 0.44])), length)
    _moustache(b)


def beard_goatee(b, length=0.07):
    _beard(b, 24, lambda A: 0.12, length, n=5, jag=0.25)
    _moustache(b, width=0.028, droop=0.035)


def beard_braided(b, length=0.15):
    beard_full(b, length=0.05)
    fr = b.fr
    p, n = b.root(0, 0.0)
    pts = grow(fr, p, n, DOWN + Vector((0, -0.25, 0)), length, 0.012, droop=0.9, segs=4, hug=False)
    for i, (p0, p1) in enumerate(zip(pts[1:], pts[2:])):
        side = Vector((1, 0, 0)) * (1 if i % 2 else -1)
        b.lock([p0 - side * 0.008, (p0 + p1) / 2, p1 + side * 0.008], 0.03, 0.016, taper=1.5)


BEARD_STYLES = {"full": beard_full, "goatee": beard_goatee, "braided": beard_braided}


def add_hair(ch, fig, atlas, style, beard=None, colour="hair_brown", seed=3, **kw):
    """Build a hairstyle and/or beard on a realised figure as one opaque atlas gear part ("Hair",
    painted as clumped hair). Returns [object]."""
    b = HairBuilder(fig, seed)
    if style:
        HAIR_STYLES[style](b, **kw)
    if beard:
        BEARD_STYLES[beard](b)
    if b.s is None or not b.s.faces:
        return []
    atlas.cell("Hair", span=(2, 2))
    atlas.hair_cells.add("Hair")
    return [armour(ch, fig, "Hair", b.s, colour, None, atlas=atlas, thick=0.0, angle=70)]  # soft: the paint carries the clumps  # noqa: F821
