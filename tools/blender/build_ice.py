"""Builds the winter maps' ice: claws, broken blocks and glacier towers, on the sculptor of build_rocks.py.

Run in a background Blender, so an open one is left alone:
  blender -b --factory-startup -P tools/blender/build_ice.py -- [--no-export] [name ...]
Writes assets/models/doodads/rocks/ice_*.glb with the rocks' two sheets. The material is
"rock_ice": data/tilesets/RockTint.gd gives it shaders/ice.gdshader and the map's own snow.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import build_rocks as rocks  # noqa: E402


class Ice(rocks.Rock):
    def claw(self, x, y, width, height, lean=(0.0, 0.0), curl=0.0, sides=7, steps=6, squash=0.8):
        """A shard drawn out by the wind: it leans, and curls over toward the tip."""
        r = self.rng
        yaw = r.uniform(0, math.tau)
        size = math.hypot(*lean) or 1.0
        way = (lean[0] / size, lean[1] / size)

        def at(t):
            k = curl * height * max(t, 0) ** 2.4
            return (x + lean[0] * height * t + way[0] * k, y + lean[1] * height * t + way[1] * k, height * t - 0.3 * (1 - t))

        def wide(t):
            return width * ((1 - t) ** 0.8 * 0.93 + 0.07) * (1 + 0.45 * max(0.0, 0.16 - t) / 0.16)

        for i in range(steps):
            t0, t1 = i / steps, (i + 1) / steps
            self.drum(at(max(t0 - 0.03, 0)), at(t1), wide(t0) * r.uniform(0.96, 1.04), wide(t1), sides=sides, squash=squash, rough=0.05, yaw=yaw)

    def icicles(self, a, b, count, length, width=0.13):
        """A fringe hanging from the line a-b."""
        for i in range(count):
            t = (i + self.rng.uniform(0.15, 0.85)) / count
            p = [a[k] + (b[k] - a[k]) * t for k in range(3)]
            h, w = length * self.rng.uniform(0.35, 1.0), width * self.rng.uniform(0.7, 1.2)
            self.drum((p[0], p[1], p[2] - h * 0.45), (p[0], p[1], p[2] + 0.12), w * 0.7, w * 1.25, sides=7, rough=0.04)
            self.drum((p[0], p[1], p[2] - h), (p[0], p[1], p[2] - h * 0.42), w * 0.22, w * 0.72, sides=7, rough=0.04)


def ice_claws_a(r):
    r.claw(-0.15, 0.1, 1.15, 3.4, lean=(0.1, 0.03), curl=0.14)
    r.claw(0.5, -0.5, 0.75, 1.9, lean=(0.17, -0.1), curl=0.12)
    r.claw(-0.65, -0.35, 0.6, 1.25, lean=(-0.05, -0.12), curl=0.1)
    r.claw(0.35, 0.75, 0.55, 0.95, lean=(0.12, 0.14))
    r.sit(-0.45, 0.65, (0.7, 0.6, 0.6))
    r.pebbles(5, 0.85, 1.1, (0.12, 0.26))


def ice_claws_b(r):
    r.claw(0.1, 0.0, 1.35, 4.2, lean=(-0.07, 0.05), curl=0.17, steps=7)
    r.claw(-0.6, 0.6, 0.95, 2.6, lean=(-0.13, 0.12), curl=0.13)
    r.claw(0.7, 0.45, 0.7, 1.7, lean=(0.05, 0.13), curl=0.1)
    r.claw(0.45, -0.75, 0.75, 1.35, lean=(0.03, -0.15), curl=0.1)
    r.claw(-0.7, -0.5, 0.5, 0.8, lean=(-0.16, -0.08))
    r.pebbles(6, 0.95, 1.3, (0.12, 0.3))


def ice_claws_c(r):
    """A low fan of shards, pushed up out of the ground by the frost."""
    for i, (h, w) in enumerate(((1.1, 0.6), (1.7, 0.75), (2.3, 0.9), (1.8, 0.75), (1.0, 0.6))):
        k = i - 2
        r.claw(0.12 * abs(k), k * 0.46, w, h, lean=(0.16 + 0.03 * abs(k), k * 0.17), curl=0.04, sides=6, squash=0.65)
    r.sit(0.75, 0.3, (0.7, 0.8, 0.5))
    r.pebbles(5, 0.8, 1.3, (0.12, 0.28))


def ice_block_a(r):
    r.block((0.0, 0.05, 0.32), (1.35, 1.75, 1.05), yaw=0.12, chamfer=(0.05, 0.2))
    r.block((0.75, -0.75, 0.14), (0.65, 0.6, 0.55), yaw=0.7, pitch=0.2)
    r.sit(-0.65, 0.85, (0.45, 0.4, 0.4), box=0.5)
    r.pebbles(4, 0.9, 1.1, (0.1, 0.2))


def ice_block_b(r):
    r.block((-0.35, -0.35, 0.3), (1.1, 1.15, 0.95), yaw=0.2)
    r.block((0.45, 0.45, 0.24), (1.0, 0.95, 0.8), yaw=-0.35)
    r.block((-0.02, 0.05, 1.02), (0.95, 1.05, 0.72), yaw=0.75, pitch=0.17)
    r.sit(0.7, -0.65, (0.5, 0.45, 0.45), box=0.5)
    r.pebbles(5, 0.9, 1.15, (0.1, 0.22))


def ice_block_c(r):
    """One slab heaved up on another."""
    r.block((0.0, -0.45, 0.16), (1.7, 1.3, 0.62), yaw=0.08)
    r.block((-0.05, 0.3, 0.55), (1.45, 1.9, 0.42), yaw=-0.1, pitch=0.42, chamfer=(0.05, 0.3))
    r.sit(0.85, 0.55, (0.55, 0.6, 0.45), box=0.5)
    r.pebbles(5, 0.95, 1.2, (0.1, 0.24))


def serac_a(r):
    """A tower of glacier ice, split into fins, with an undercut shelf at its foot."""
    r.sit(0.35, 0.3, (3.4, 3.6, 9.6), points=26, box=0.45, taper=0.62, lean=(0.05, 0.1), sink=0.14, yaw=0.2)
    r.sit(0.9, 1.7, (2.2, 2.3, 6.2), points=22, box=0.4, taper=0.55, lean=(-0.03, 0.12), sink=0.14, yaw=0.5)
    r.sit(-0.55, -0.9, (2.3, 2.4, 5.6), points=22, box=0.45, taper=0.5, lean=(-0.05, -0.1), sink=0.14, yaw=-0.1)
    r.sit(-0.2, -2.0, (2.2, 1.7, 2.9), points=20, box=0.5, taper=-0.12, sink=0.2, yaw=0.1)
    r.block((-0.45, -2.15, 2.2), (3.1, 2.4, 0.75), yaw=-0.12, chamfer=(0.1, 0.4), skew=0.14)
    r.icicles((-1.85, -2.9, 2.0), (-1.7, -1.45, 2.0), 4, 1.3, 0.3)
    r.icicles((-1.45, -3.15, 2.0), (0.75, -3.3, 2.0), 6, 1.15, 0.28)
    r.sit(-1.5, 1.5, (1.7, 1.8, 2.4), points=18, box=0.4, taper=0.3, sink=0.25)
    r.claw(1.6, -1.5, 1.1, 2.3, lean=(0.14, -0.08), curl=0.08)


def serac_b(r):
    """Leaning sheets of ice, like a book pushed over."""
    for y, h, w, lean in ((1.9, 3.4, 2.2, 0.24), (0.95, 5.4, 2.7, 0.2), (0.0, 6.6, 2.9, 0.16), (-1.0, 4.6, 2.5, 0.12), (-1.9, 2.7, 2.0, 0.1)):
        r.sit(r.rng.uniform(-0.3, 0.3), y, (w, 1.25, h * 1.16), points=22, box=0.55, taper=0.42, lean=(0.03, lean), sink=0.14, yaw=r.rng.uniform(-0.18, 0.18))
    r.sit(1.35, 1.2, (1.3, 1.2, 1.4), box=0.45)
    r.sit(-1.35, -0.9, (1.2, 1.2, 1.0), box=0.5)


def look(facet, chisel, crack, cut, voxel, bed=0.0, ledge=0.0, flute=0.0):
    k = rocks.look(facet, chisel, bed=bed, ledge=ledge, crack=crack, cut=cut, grain=0.004, flute=flute)
    return dict(k, mat="rock_ice", voxel=voxel)


CLAW = look(0.5, 0.05, 0.9, 0.014, 0.016, flute=0.012)
BLOCK = look(0.48, 0.045, 0.6, 0.014, 0.011)
TOWER = look(1.0, 0.14, 1.6, 0.05, 0.036, bed=1.3, ledge=0.03, flute=0.05)

ICE = {
    "ice_claws_a": (ice_claws_a, 121, 800, 512, CLAW),
    "ice_claws_b": (ice_claws_b, 122, 950, 512, CLAW),
    "ice_claws_c": (ice_claws_c, 123, 750, 512, CLAW),
    "ice_block_a": (ice_block_a, 124, 600, 512, BLOCK),
    "ice_block_b": (ice_block_b, 125, 700, 512, BLOCK),
    "ice_block_c": (ice_block_c, 126, 650, 512, BLOCK),
    "serac_a": (serac_a, 127, 2400, 1024, TOWER),
    "serac_b": (serac_b, 128, 1700, 1024, TOWER),
}
rocks.ROCKS.update(ICE)

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for key in [a for a in args if a in ICE] or ICE:
        rocks.build(key, "--no-export" not in args, Ice)
