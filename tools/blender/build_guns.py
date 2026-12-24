"""The ten guns: dieselpunk, after the Engineering Bench drawings (ui/workshop/StyleOutline.gd).
Same kit, look and options as build_swords.py.
    blender -b --factory-startup --python tools/blender/build_guns.py -- <name> [--review <dir>] [--draft] [--views left,rear,right]
Pieces are placed by (f, u): f metres ahead of the trigger hand, u metres above it, x to the shooter's right.
Sight lines the aim poses expect: pistols u 0.106, long guns 0.118, machine gun 0.2.
"""
import math
import os
import sys
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_greatswords as gs
from build_casters import hide
from build_greatswords import BRASS, IRON, STEEL, Sword, lathe, loft, metal, oval, prism, rivet
from build_swords import ball, carved, rod

BLUED = dict(base=(0.085, 0.1, 0.14), stain=(0.035, 0.036, 0.045), bright=(0.5, 0.54, 0.6), rough=0.3, metallic=0.55, stain_k=0.4, brush=0.6, wear=0.8)
OLIVE = dict(base=(0.13, 0.145, 0.075), stain=(0.06, 0.06, 0.035), bright=(0.42, 0.42, 0.38), rough=0.5, metallic=0.3, stain_k=0.5, brush=0.2, wear=0.9)
NICKEL = dict(base=(0.5, 0.49, 0.46), stain=(0.22, 0.2, 0.17), bright=(0.93, 0.92, 0.88), rough=0.26, metallic=0.6, stain_k=0.4, brush=0.4)
WALNUT = ((0.16, 0.07, 0.03), (0.045, 0.018, 0.009), (0.28, 0.14, 0.066), 0.5, (1, 1, 0.1), 0.4)
CHERRY = ((0.24, 0.075, 0.03), (0.075, 0.02, 0.01), (0.38, 0.15, 0.065), 0.45, (1, 1, 0.1), 0.38)
BORE = dict(base=(0.012, 0.012, 0.014), stain=(0.007, 0.007, 0.008), bright=(0.03, 0.03, 0.033), rough=0.75, metallic=0.1, wear=0.0, brush=0.0)
GLASS = dict(base=(0.03, 0.06, 0.09), stain=(0.02, 0.04, 0.06), bright=(0.2, 0.3, 0.36), rough=0.08, metallic=0.4, wear=0.0, brush=0.0, pits=0.0)

SIDE = Matrix(((0, -1, 0, 0), (0, 0, -1, 0), (1, 0, 0, 0), (0, 0, 0, 1)))   # prism (f, u) across the gun
TURN = Matrix(((0, 0, -1, 0), (1, 0, 0, 0), (0, -1, 0, 0), (0, 0, 0, 1)))   # review pose: muzzle to -X, top up


class Gun(Sword):
    def __init__(self, name, **surfaces):
        super().__init__(name, {"bore": metal("bore", **BORE), "iron": metal("iron", **IRON), "brass": metal("brass", **BRASS), **surfaces})

    def side(self, mat, profile, width, x=0.0, bevel=0.0015):
        return self.add(prism(profile, width), mat, Matrix.Translation((x, 0, 0)) @ SIDE, bevel=bevel)

    def box(self, mat, f0, f1, u0, u1, width, x=0.0, bevel=0.0015):
        return self.side(mat, [(f0, u0), (f1, u0), (f1, u1), (f0, u1)], width, x, bevel)

    def tube(self, mat, rows, u, x=0.0, n=12, angle=40):
        """rows: (f, radius), rear to front."""
        return self.add(lathe(rows, n), mat, Matrix.Translation((x, -u, 0)), angle=angle)

    def cross(self, mat, f, u, rows, n=12, angle=40):
        """A turned piece whose axis runs across the gun. rows: (x, radius)."""
        return self.add(lathe(rows, n), mat, Matrix.Translation((0, -u, f)) @ Matrix.Rotation(math.pi / 2, 4, "Y"), angle=angle)

    def body(self, mat, rows, n=12, power=0.8, angle=50):
        """Rounded furniture along the gun. rows: (f, bottom, top, half width)."""
        return self.add(loft([[(x, y - (b + t) / 2, f) for x, y, _ in oval(w, (t - b) / 2, 0, n, power)] for f, b, t, w in rows], True), mat, angle=angle)

    def grip(self, mat, rows=None, n=12, cap="iron"):
        """Pistol grip leaning back 17 degrees. rows: (u, f of its middle, half depth, half width), bottom to top."""
        rows = rows or [(-0.072, -0.031, 0.0215, 0.0155), (-0.066, -0.029, 0.0245, 0.0178), (-0.045, -0.021, 0.0215, 0.017), (-0.012, -0.008, 0.0205, 0.0165), (0.016, -0.001, 0.0225, 0.016), (0.04, 0.002, 0.027, 0.0155)]
        self.add(loft([[(x, -u, c + y) for x, y, _ in oval(w, d, 0, n, 0.85)] for u, c, d, w in rows], True), mat, angle=50)
        if cap:
            u, c, d, w = rows[0]
            self.add(loft([[(x, -(u - dz), c - 0.001 + y) for x, y, _ in oval(w * k, d * k, 0, n, 0.85)] for dz, k in ((0.0055, 0.86), (0.004, 1.0), (-0.002, 1.04))], True), cap, angle=40)
        return self

    def studs(self, mat, spots, half, r=0.003, seg=7, sides=(1, -1)):
        for f, u in spots:
            for sg in sides:
                self.add(rivet(r, seg), mat, Matrix.Translation((sg * half, -u, f)) @ Matrix.Rotation(sg * math.pi / 2, 4, "Y"))
        return self

    def holes(self, spots, r, seg=8):
        """Dark vents: (f, u, x, turn) with turn the way they face about the barrel, 0 = right, 90 = up."""
        for f, u, x, turn in spots:
            a = math.radians(turn)
            d = Vector((math.cos(a), -math.sin(a), 0))
            self.add(lathe([(-0.002, r), (0.0004, r), (0.0004, 0.0)], seg, False), "bore", Matrix.Translation((x, -u, f)) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4())
        return self

    def jacket_holes(self, fs, u, radius, r, turns=(20, 90, 160, 200, 340)):
        k = math.cos(math.pi / 12)                                    # the flats of a twelve-sided jacket
        return self.holes([(f, u + radius * k * math.sin(math.radians(a)), radius * k * math.cos(math.radians(a)), a) for f in fs for a in turns], r)

    def strap(self, mat, path, r=0.0032, x=0.0, n=12, flat=0.6):
        return self.add(rod([(x, -u, f) for f, u in path], r, r, n, 6, flat), mat, angle=60)

    def trigger(self, f=0.03, u=0.03, mat="iron", back=0.036):
        self.strap(mat, [(f - back, u + 0.004), (f - back * 0.75, u - 0.022), (f - 0.004, u - 0.03), (f + 0.026, u - 0.022), (f + 0.034, u + 0.006)], 0.0034, n=12)
        self.strap("iron", [(f, u + 0.008), (f + 0.004, u - 0.006), (f + 0.0095, u - 0.0165)], 0.0026, n=5, flat=1.0)
        return self

    def muzzle_hole(self, f, r, u, x=0.0):
        return self.tube("bore", [(f - 0.004, r), (f + 0.0006, r), (f + 0.0006, 0.0)], u, x, 10)

    def gauge(self, f, u, half, r=0.0105, side=-1):
        """A small lit gauge in a brass bezel, on the side the shooter sees. It takes the damage-type colour."""
        m = Matrix.Translation((side * half, -u, f)) @ Matrix.Rotation(side * math.pi / 2, 4, "Y")
        self.add(lathe([(-0.002, r), (0.0028, r), (0.0045, r * 0.86), (0.0036, r * 0.72), (0.0012, r * 0.68)], 14), "brass", m, angle=38)
        self.glow(lathe([(0.0, r * 0.7), (0.0026, r * 0.66), (0.0036, 0.0)], 10), m)
        self.add(prism([(-0.0009, 0), (0.0009, 0), (0, r * 0.6)], 0.0008), "bore", m @ Matrix.Translation((0, 0, 0.0042)) @ Matrix.Rotation(math.pi / 2, 4, "X") @ Matrix.Rotation(0.7, 4, "Y"))
        return self

    def butt(self, mat, f0=-0.045, top=0.09, plate="iron", length=0.3, drop=-0.036, w=0.021):
        """Shoulder stock, kept clear of the hand's web until it is behind it."""
        self.body(mat, [(-length, drop, top - 0.022, w), (-length + 0.05, drop + 0.008, top - 0.018, w), (-0.17, 0.0, top - 0.011, w * 0.97), (-0.115, 0.027, top - 0.006, w * 0.9), (-0.08, 0.038, top - 0.003, w * 0.85), (f0, 0.038, top - 0.004, w * 0.82)], 14)
        self.body(plate, [(-length - 0.011, drop + 0.003, top - 0.026, w * 0.9), (-length - 0.008, drop - 0.002, top - 0.0205, w * 1.05), (-length + 0.001, drop - 0.002, top - 0.0205, w * 1.05)], 14, angle=35)
        return self

    def telescope(self, f0, f1, u, r=0.0155, mount=0.118):
        m = (f0 + f1) / 2
        self.tube("brass", [(f0, r * 1.12), (f0 + 0.004, r * 1.32), (f0 + 0.03, r * 1.32), (f0 + 0.042, r * 0.84), (f1 - 0.055, r * 0.84), (f1 - 0.03, r * 1.45), (f1 - 0.004, r * 1.5), (f1, r * 1.3)], u, n=14)
        self.tube("glass", [(f0 - 0.0008, 0.0), (f0 - 0.0008, r * 1.08), (f0 + 0.003, r * 1.08)], u, n=14)
        self.tube("glass", [(f1 - 0.003, r * 1.25), (f1 + 0.0008, r * 1.25), (f1 + 0.0008, 0.0)], u, n=14)
        for f in (m - 0.034, m + 0.03):
            self.tube("iron", [(f - 0.006, r * 0.85), (f - 0.006, r * 1.08), (f + 0.006, r * 1.08), (f + 0.006, r * 0.85)], u, n=12)
            self.box("iron", f - 0.006, f + 0.006, mount - 0.006, u - r * 0.8, 0.013, bevel=0.0012)
        self.tube("iron", [(m - 0.007, r * 0.8), (m - 0.007, r * 1.0), (m + 0.004, r * 1.0), (m + 0.004, r * 0.8)], u, n=12)
        self.add(lathe([(0, 0.0065), (0.009, 0.0065), (0.0105, 0.005), (0.0105, 0)], 10), "iron", Matrix.Translation((0, -u - r * 0.8, m - 0.0015)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
        self.cross("iron", m - 0.0015, u, [(-r * 0.8 - 0.0105, 0.0), (-r * 0.8 - 0.0105, 0.0055), (-r * 0.8, 0.0065)], 10)
        return self

    def post(self, mat, f, base, top, w=0.004, long=0.012):
        return self.side(mat, [(f - long * 0.6, base), (f + long * 0.6, base), (f + long * 0.2, top), (f - long * 0.3, top)], w, bevel=0.0006)

    def notch(self, mat, f, base, top, w=0.016, long=0.01):
        self.box(mat, f - long / 2, f + long / 2, base, top - 0.006, w, bevel=0.0008)
        for sg in (1, -1):
            self.box(mat, f - long / 2, f + long / 2, top - 0.008, top, w * 0.34, sg * w * 0.33, bevel=0.0006)
        return self

    def join(self):
        super().join()
        vs = [v.co for v in self.mesh.data.vertices]
        f0, f1, u0, u1 = min(v.z for v in vs), max(v.z for v in vs), min(-v.y for v in vs), max(-v.y for v in vs)
        c, half = (-(f0 + f1) / 2, 0.0, (u0 + u1) / 2), max((f1 - f0) * 0.52 * 0.42, (u1 - u0) * 0.56)
        self.views = (("left", (0.0, -1, 0.12), c, half, (1500, 630)), ("right", (0.0, 1, 0.12), c, half, (1500, 630)),
                      ("rear", (0.75, -0.75, 0.55), (0.0, 0.0, 0.04), 0.16, (1300, 900)))
        return self


def wood(name="wood", kind=WALNUT):
    return carved(name, *kind)


def service_pistol():
    """Broomhandle: box magazine ahead of the trigger, slim stepped barrel, ring hammer."""
    g = Gun("Service Pistol", blued=metal("blued", **BLUED), wood=wood())
    g.grip("wood", [(-0.078, -0.03, 0.0225, 0.0165), (-0.07, -0.0285, 0.0255, 0.0185), (-0.045, -0.02, 0.0195, 0.0168), (-0.01, -0.007, 0.0175, 0.0158), (0.018, 0.0, 0.0195, 0.015), (0.036, 0.003, 0.023, 0.0145)])
    g.side("blued", [(-0.034, 0.036), (0.074, 0.036), (0.074, -0.004), (0.108, -0.004), (0.108, 0.042), (0.128, 0.052), (0.128, 0.084), (0.114, 0.091), (-0.03, 0.091), (-0.044, 0.07)], 0.028, bevel=0.0024)
    g.box("iron", 0.071, 0.111, -0.009, 0.0, 0.031)
    for sg in (1, -1):
        g.side("blued", [(-0.018, 0.053), (0.062, 0.053), (0.062, 0.08), (-0.018, 0.08)], 0.002, sg * 0.0146, 0.0008)
        g.side("brass", [(0.08, 0.008), (0.102, 0.008), (0.102, 0.03), (0.08, 0.03)], 0.002, sg * 0.0146, 0.0007)
    g.studs("iron", [(-0.026, 0.045), (0.066, 0.045), (0.116, 0.074)], 0.0138, 0.0032)
    g.tube("blued", [(0.12, 0.0125), (0.146, 0.0125), (0.15, 0.0095), (0.212, 0.0082), (0.214, 0.0108), (0.226, 0.0108), (0.228, 0.0085)], 0.07, n=12)
    g.muzzle_hole(0.228, 0.0052, 0.07)
    g.post("blued", 0.219, 0.078, 0.106, 0.0035, 0.012)
    g.notch("iron", 0.018, 0.089, 0.106, 0.017, 0.013)
    g.box("iron", -0.052, -0.02, 0.064, 0.086, 0.017, bevel=0.002)
    for i in range(4):
        g.box("iron", -0.05 + i * 0.006, -0.0475 + i * 0.006, 0.066, 0.084, 0.0215, bevel=0)
    g.cross("iron", -0.056, 0.083, [(-0.0036, 0.004), (-0.0036, 0.0085), (0.0036, 0.0085), (0.0036, 0.004)], 12)
    g.box("iron", -0.054, -0.04, 0.07, 0.082, 0.0065)
    g.gauge(0.045, 0.0665, 0.0154, 0.0095)
    g.trigger(0.034, 0.034)
    return g, {"muzzle": (0, -0.07, 0.23)}


def revolver():
    """Hand cannon: vented rib, fluted cylinder, bird's-head grip."""
    g = Gun("Revolver", steel=metal("steel", **NICKEL), blued=metal("blued", **BLUED), wood=wood(kind=CHERRY))
    g.grip("wood", [(-0.07, -0.04, 0.013, 0.012), (-0.063, -0.036, 0.0245, 0.0178), (-0.04, -0.022, 0.0225, 0.0178), (-0.01, -0.0085, 0.0185, 0.0162), (0.016, -0.002, 0.0205, 0.015), (0.034, 0.0, 0.026, 0.014)], cap=None)
    g.side("steel", [(-0.03, 0.03), (0.074, 0.03), (0.09, 0.038), (0.09, 0.092), (-0.012, 0.092), (-0.03, 0.074), (-0.04, 0.054)], 0.0185, bevel=0.003)
    g.box("steel", -0.004, 0.009, 0.034, 0.09, 0.034, bevel=0.003)
    # Cylinder: chambers bright at the rear, flutes cut in dark.
    g.tube("blued", [(0.0125, 0.022), (0.015, 0.0255), (0.064, 0.0255), (0.07, 0.0225)], 0.063, n=18, angle=30)
    for k in range(6):
        a = math.pi / 3 * k + math.pi / 6
        flute = [(-0.0045, 0.0365), (-0.0032, 0.032), (0, 0.03), (0.0032, 0.032), (0.0045, 0.0365), (0.0045, 0.0645), (-0.0045, 0.0645)]
        g.add(prism(flute, 0.003), "bore", Matrix.Translation((0, -0.063, 0)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((0, -0.0245, 0)))
        x, u = 0.0165 * math.cos(a + 0.52), 0.063 + 0.0165 * math.sin(a + 0.52)
        g.tube("brass", [(0.0105, 0.0), (0.0105, 0.0052), (0.014, 0.0052)], u, x, 7)
    g.tube("steel", [(0.085, 0.0155), (0.092, 0.0165), (0.1, 0.0138), (0.226, 0.0125), (0.228, 0.0155), (0.24, 0.0155), (0.243, 0.0135)], 0.074, n=14)
    g.muzzle_hole(0.243, 0.0085, 0.074)
    g.tube("steel", [(0.088, 0.0066), (0.188, 0.0066), (0.194, 0.0045)], 0.052, n=8)
    g.box("steel", 0.084, 0.238, 0.0905, 0.0985, 0.0095, bevel=0.0012)
    for i in range(6):
        g.box("steel", 0.094 + i * 0.026, 0.102 + i * 0.026, 0.084, 0.092, 0.007, bevel=0)
    g.post("blued", 0.227, 0.097, 0.107, 0.0035, 0.016)
    g.notch("blued", 0.0, 0.089, 0.106, 0.015, 0.01)
    g.side("blued", [(-0.03, 0.058), (-0.014, 0.066), (-0.022, 0.082), (-0.038, 0.09), (-0.05, 0.086), (-0.037, 0.078)], 0.0085, bevel=0.0015)
    g.studs("brass", [(-0.0215, -0.022)], 0.0172, 0.0052, 9)
    g.studs("steel", [(0.078, 0.042), (-0.02, 0.05)], 0.0088, 0.0034)
    g.gauge(-0.013, 0.0725, 0.0092, 0.0085)
    g.trigger(0.036, 0.032, "steel")
    return g, {"muzzle": (0, -0.074, 0.245)}


def machine_pistol():
    """Tube receiver, stubby vented jacket, long stick magazine ahead of the trigger."""
    g = Gun("Machine Pistol", steel=metal("steel", **STEEL), leather=hide("leather", (0.1, 0.042, 0.02), (0.03, 0.012, 0.007), (0.2, 0.095, 0.048)))
    g.grip("leather")
    g.tube("iron", [(-0.075, 0.016), (-0.072, 0.0205), (0.13, 0.0205), (0.133, 0.018)], 0.076, n=14)
    g.tube("steel", [(-0.092, 0.011), (-0.089, 0.0165), (-0.075, 0.0175), (-0.074, 0.014)], 0.076, n=14)
    g.box("iron", -0.055, 0.105, 0.036, 0.066, 0.026, bevel=0.0025)
    g.tube("steel", [(0.128, 0.0215), (0.13, 0.0238), (0.198, 0.0238), (0.201, 0.021), (0.201, 0.012)], 0.076, n=12, angle=25)
    g.jacket_holes((0.146, 0.165, 0.184), 0.076, 0.0238, 0.0058)
    g.tube("iron", [(0.196, 0.0095), (0.222, 0.0095), (0.223, 0.0125), (0.235, 0.0125), (0.237, 0.0105)], 0.076, n=10)
    g.muzzle_hole(0.237, 0.0058, 0.076)
    # Magazine in its well.
    g.box("iron", 0.066, 0.106, 0.018, 0.042, 0.03, bevel=0.002)
    g.side("steel", [(0.072, -0.1), (0.1, -0.104), (0.1, 0.022), (0.072, 0.022)], 0.02, bevel=0.0018)
    g.side("iron", [(0.069, -0.108), (0.103, -0.112), (0.103, -0.102), (0.069, -0.098)], 0.024, bevel=0.0015)
    for i in range(4):
        for sg in (1, -1):
            g.box("iron", 0.076, 0.096, -0.082 + i * 0.022, -0.079 + i * 0.022, 0.0016, sg * 0.0102, 0)
    g.box("bore", 0.03, 0.075, 0.078, 0.09, 0.004, 0.0185, 0)
    g.cross("steel", 0.062, 0.084, [(0.016, 0.0036), (0.034, 0.0036), (0.035, 0.0062), (0.045, 0.0062), (0.046, 0.0045)], 9)
    g.studs("brass", [(-0.044, 0.05), (0.02, 0.05), (0.094, 0.052)], 0.0128, 0.003)
    g.notch("iron", -0.045, 0.092, 0.107, 0.016, 0.012)
    g.post("iron", 0.19, 0.096, 0.107, 0.0035, 0.012)
    g.gauge(0.05, 0.078, 0.0198, 0.0105)
    g.trigger(0.034, 0.036)
    return g, {"muzzle": (0, -0.076, 0.24)}


def smg():
    """Trench broom: drum magazine, finned barrel, slotted compensator, grooved wooden fore-end."""
    g = Gun("Submachine Gun", blued=metal("blued", **BLUED), steel=metal("steel", **STEEL), wood=wood())
    g.grip("wood")
    g.butt("wood", -0.05, 0.088)
    g.side("blued", [(-0.07, 0.036), (0.215, 0.036), (0.215, 0.092), (0.2, 0.1), (-0.055, 0.1), (-0.07, 0.09)], 0.04, bevel=0.0035)
    for sg in (1, -1):
        g.side("steel", [(-0.045, 0.049), (0.075, 0.049), (0.075, 0.077), (-0.045, 0.077)], 0.002, sg * 0.0205, 0.0008)
    g.studs("brass", [(-0.058, 0.045), (-0.012, 0.0425), (0.034, 0.0425), (0.08, 0.0425), (0.2, 0.045), (0.2, 0.085), (0.1, 0.085)], 0.0198, 0.003, 6)
    # Drum, across the gun.
    g.cross("blued", 0.136, -0.004, [(-0.029, 0.047), (-0.026, 0.051), (0.026, 0.051), (0.029, 0.047)], 20, 30)
    for sg in (1, -1):
        g.cross("steel", 0.136, -0.004, sorted([(sg * 0.027, 0.041), (sg * 0.0315, 0.039), (sg * 0.0315, 0.029), (sg * 0.029, 0.027)]), 18, 30)
        g.cross("brass", 0.136, -0.004, sorted([(sg * 0.027, 0.013), (sg * 0.035, 0.0115), (sg * 0.0365, 0.0)]), 12, 30)
    # Finned barrel.
    g.tube("blued", [(0.21, 0.0125), (0.36, 0.0115)], 0.078, n=10)
    for i in range(8):
        f = 0.224 + i * 0.0162
        g.tube("steel", [(f, 0.011), (f + 0.0008, 0.0185), (f + 0.0044, 0.0185), (f + 0.0052, 0.011)], 0.078, n=12, angle=30)
    g.tube("steel", [(0.352, 0.013), (0.354, 0.0165), (0.396, 0.0165), (0.399, 0.0145)], 0.078, n=14)
    g.holes([(0.363 + i * 0.011, 0.094, 0, 90) for i in range(3)], 0.0036, 6)
    g.muzzle_hole(0.399, 0.0088, 0.078)
    # Fore-end under the barrel.
    g.body("wood", [(0.212, 0.04, 0.066, 0.018), (0.218, 0.036, 0.067, 0.0205)] + [(0.23 + 0.018 * i + d, 0.036 + s, 0.067, 0.0205 - s) for i in range(5) for d, s in ((0.0, 0.0), (0.005, 0.0022), (0.01, 0.0))] + [(0.324, 0.04, 0.066, 0.0175)], 12)
    g.cross("steel", 0.05, 0.086, [(0.018, 0.004), (0.036, 0.004), (0.037, 0.0068), (0.048, 0.0068), (0.049, 0.005)], 9)
    g.notch("steel", -0.045, 0.098, 0.118, 0.018, 0.014)
    g.post("steel", 0.385, 0.092, 0.118, 0.004, 0.016)
    g.gauge(0.012, 0.063, 0.0212, 0.011)
    g.trigger(0.034, 0.036)
    return g, {"muzzle": (0, -0.078, 0.402), "offhand_grip": (0, -0.018, 0.272)}


def battle_rifle():
    """Heavy automatic rifle: riveted olive receiver, box magazine, wooden handguard with vents, finned brake, brass telescope."""
    g = Gun("Battle Rifle", olive=metal("olive", **OLIVE), steel=metal("steel", **STEEL), blued=metal("blued", **BLUED), wood=wood(), glass=metal("glass", **GLASS))
    g.grip("wood")
    g.butt("wood", -0.06, 0.1)
    g.side("olive", [(-0.075, 0.036), (0.27, 0.036), (0.27, 0.1), (0.255, 0.112), (-0.05, 0.112), (-0.075, 0.098)], 0.044, bevel=0.004)
    for sg in (1, -1):
        g.side("olive", [(-0.05, 0.05), (0.09, 0.05), (0.09, 0.092), (-0.05, 0.092)], 0.0024, sg * 0.0226, 0.0009)
    g.studs("iron", [(-0.064, 0.044), (0.0, 0.0425), (0.06, 0.0425), (0.255, 0.046), (0.255, 0.096), (0.18, 0.104), (0.11, 0.104)], 0.0218, 0.0034, 6)
    g.box("bore", 0.108, 0.165, 0.074, 0.094, 0.003, 0.021, 0)
    g.box("steel", 0.108, 0.15, 0.077, 0.091, 0.004, 0.0212, 0.0006)
    g.cross("steel", 0.152, 0.084, [(0.02, 0.0042), (0.04, 0.0042), (0.041, 0.0072), (0.052, 0.0072), (0.053, 0.005)], 9)
    # Magazine.
    g.side("iron", [(0.148, 0.014), (0.222, 0.014), (0.222, 0.04), (0.148, 0.04)], 0.036, bevel=0.002)
    g.side("blued", [(0.17, -0.094), (0.234, -0.076), (0.216, 0.018), (0.154, 0.018)], 0.028, bevel=0.0024)
    g.side("steel", [(0.168, -0.103), (0.24, -0.083), (0.2375, -0.073), (0.166, -0.093)], 0.032, bevel=0.0016)
    for sg in (1, -1):
        for d in (0.0, 0.022):
            g.side("blued", [(0.184 + d, -0.074 + d * 0.28), (0.19 + d, -0.0725 + d * 0.28), (0.179 + d, 0.004), (0.173 + d, 0.004)], 0.002, sg * 0.0142, 0)
    # Handguard, barrel, gas tube.
    g.body("wood", [(0.266, 0.042, 0.099, 0.022), (0.274, 0.04, 0.102, 0.0245), (0.48, 0.042, 0.1, 0.0225), (0.49, 0.046, 0.096, 0.0195)], 14, 0.72)
    for sg in (1, -1):
        g.holes([(0.305 + i * 0.034, 0.078, sg * (0.0236 - i * 0.0003), 0 if sg > 0 else 180) for i in range(5)], 0.0072)
    for f in (0.272, 0.482):
        g.body("steel", [(f - 0.005, 0.0385, 0.1025, 0.0255), (f + 0.005, 0.0385, 0.1025, 0.0255)], 14, 0.72)
    g.tube("blued", [(0.48, 0.0135), (0.56, 0.0125), (0.562, 0.0155), (0.578, 0.0155), (0.58, 0.011), (0.665, 0.0105)], 0.082, n=12)
    g.tube("steel", [(0.482, 0.0075), (0.565, 0.0075), (0.572, 0.005)], 0.058, n=8)
    g.box("steel", 0.558, 0.573, 0.055, 0.076, 0.01)
    g.tube("steel", [(0.655, 0.0125), (0.658, 0.016), (0.728, 0.016), (0.731, 0.0125)], 0.082, n=12)
    for i in range(4):
        f = 0.666 + i * 0.0155
        g.tube("steel", [(f, 0.015), (f + 0.001, 0.0225), (f + 0.006, 0.0225), (f + 0.007, 0.015)], 0.082, n=12, angle=30)
    g.muzzle_hole(0.731, 0.0078, 0.082)
    g.post("steel", 0.57, 0.094, 0.116, 0.004, 0.018)
    g.telescope(-0.03, 0.2, 0.15, 0.0155, 0.112)
    g.gauge(0.02, 0.071, 0.0238, 0.0125)
    g.trigger(0.034, 0.036)
    return g, {"muzzle": (0, -0.082, 0.734), "offhand_grip": (0, -0.02, 0.4)}


def bolt_rifle():
    """Marksman's rifle: full-length walnut, turned bolt, two brass-lined bands, long telescope."""
    g = Gun("Bolt Action Rifle", blued=metal("blued", **BLUED), steel=metal("steel", **STEEL), wood=wood(), glass=metal("glass", **GLASS))
    g.grip("wood", [(-0.062, -0.031, 0.014, 0.0125), (-0.056, -0.028, 0.022, 0.017), (-0.036, -0.018, 0.022, 0.0172), (-0.008, -0.006, 0.0215, 0.0165), (0.018, 0.0, 0.025, 0.0165), (0.04, 0.0, 0.034, 0.0165)], cap=None)
    g.butt("wood", -0.02, 0.084, "brass", 0.31, -0.036, 0.0215)
    g.body("wood", [(-0.03, 0.036, 0.079, 0.0185), (0.02, 0.024, 0.08, 0.0225), (0.1, 0.014, 0.08, 0.0245), (0.3, 0.016, 0.08, 0.0225), (0.5, 0.028, 0.08, 0.0195), (0.515, 0.036, 0.078, 0.016)], 14, 0.75)
    g.body("blued", [(-0.045, 0.07, 0.104, 0.014), (-0.04, 0.066, 0.107, 0.0168), (0.16, 0.066, 0.107, 0.0168), (0.166, 0.07, 0.104, 0.0145)], 12, 0.85, 35)
    g.tube("steel", [(-0.082, 0.007), (-0.08, 0.0105), (-0.05, 0.0112), (-0.045, 0.0095)], 0.09, n=12)
    g.box("bore", 0.035, 0.1, 0.09, 0.1025, 0.006, 0.0145, 0)
    # Bolt handle turned down on the right.
    g.add(rod([(0.012, -0.092, 0.012), (0.032, -0.089, 0.01), (0.047, -0.072, 0.004), (0.054, -0.054, -0.002)], 0.0056, 0.0044, 9, 7), "steel", angle=60)
    g.add(ball(0.0112, 1.0, 10), "steel", Matrix.Translation((0.056, -0.047, -0.004)), angle=60)
    g.tube("blued", [(0.16, 0.0145), (0.22, 0.0118), (0.655, 0.0098), (0.657, 0.0128), (0.692, 0.0128), (0.695, 0.011)], 0.09, n=12)
    g.muzzle_hole(0.695, 0.0062, 0.09)
    for f, b, w in ((0.31, 0.0155, 0.0232), (0.47, 0.0245, 0.0212)):
        g.body("brass", [(f - 0.007, b, 0.1035, w), (f + 0.007, b, 0.1035, w)], 14, 0.75)
        g.studs("iron", [(f, 0.055)], w - 0.0004, 0.003)
    g.strap("iron", [(0.31, 0.016), (0.3, 0.003), (0.32, 0.003), (0.311, 0.016)], 0.002, n=8, flat=1.0)
    g.box("steel", 0.075, 0.142, -0.006, 0.02, 0.026, bevel=0.0025)
    g.post("blued", 0.672, 0.1, 0.12, 0.0035, 0.018)
    g.telescope(-0.075, 0.185, 0.152, 0.0175, 0.107)
    g.studs("brass", [(0.02, 0.05), (0.13, 0.05)], 0.0226, 0.005, 9)
    g.gauge(0.03, 0.0865, 0.0164, 0.0115)
    g.trigger(0.034, 0.026, "blued")
    return g, {"muzzle": (0, -0.09, 0.698), "offhand_grip": (0, 0.004, 0.36)}


def lever_rifle():
    """Brass-framed repeater: loop lever, octagonal barrel, tube magazine."""
    g = Gun("Lever Action Rifle", blued=metal("blued", **BLUED), steel=metal("steel", **STEEL), wood=wood(kind=CHERRY))
    g.butt("wood", -0.02, 0.09, "brass", 0.31, -0.04, 0.0215)
    g.grip("wood", [(-0.05, -0.024, 0.0155, 0.0135), (-0.044, -0.021, 0.0195, 0.0165), (-0.02, -0.011, 0.019, 0.0165), (0.01, -0.002, 0.021, 0.016), (0.04, 0.0, 0.03, 0.0165)], cap=None)
    g.side("brass", [(-0.045, 0.038), (0.145, 0.034), (0.15, 0.04), (0.15, 0.106), (0.03, 0.108), (-0.02, 0.1), (-0.045, 0.086)], 0.036, bevel=0.0035)
    for sg in (1, -1):
        g.side("brass", [(0.0, 0.05), (0.095, 0.05), (0.108, 0.07), (0.095, 0.092), (0.0, 0.088)], 0.002, sg * 0.0186, 0.0008)
    g.box("steel", 0.045, 0.08, 0.06, 0.08, 0.002, 0.0202, 0.0006)
    g.studs("iron", [(-0.03, 0.05), (-0.012, 0.094), (0.13, 0.046), (0.136, 0.094)], 0.0178, 0.0034, 6)
    # Loop lever round the hand.
    g.strap("steel", [(0.062, 0.036), (0.07, 0.008), (0.066, -0.038), (0.034, -0.062), (-0.018, -0.07), (-0.058, -0.06), (-0.064, -0.034), (-0.048, -0.012), (-0.034, 0.012), (-0.03, 0.04)], 0.0042, n=26, flat=0.7)
    g.strap("iron", [(0.032, 0.038), (0.036, 0.024), (0.042, 0.012)], 0.0026, n=5, flat=1.0)
    g.body("wood", [(0.148, 0.044, 0.09, 0.0205), (0.156, 0.041, 0.092, 0.0225), (0.38, 0.044, 0.09, 0.0205), (0.395, 0.047, 0.088, 0.0185)], 14, 0.75)
    g.body("brass", [(0.39, 0.0425, 0.094, 0.0215), (0.407, 0.0425, 0.094, 0.0215)], 14, 0.75)
    g.tube("blued", [(0.14, 0.0142), (0.65, 0.0126), (0.652, 0.011)], 0.096, n=8, angle=20)
    g.muzzle_hole(0.652, 0.0066, 0.096)
    g.tube("blued", [(0.39, 0.0098), (0.585, 0.0098), (0.588, 0.0115), (0.597, 0.0115), (0.6, 0.009)], 0.067, n=10)
    g.body("brass", [(0.535, 0.0555, 0.1105, 0.0152), (0.547, 0.0555, 0.1105, 0.0152)], 12, 0.85)
    g.side("steel", [(-0.034, 0.082), (-0.016, 0.09), (-0.028, 0.102), (-0.05, 0.106), (-0.055, 0.1), (-0.042, 0.094)], 0.0085, bevel=0.0014)
    g.notch("steel", 0.185, 0.106, 0.119, 0.015, 0.014)
    g.post("steel", 0.635, 0.105, 0.119, 0.0035, 0.018)
    g.gauge(0.022, 0.0695, 0.0192, 0.012)
    return g, {"muzzle": (0, -0.096, 0.655), "offhand_grip": (0, -0.022, 0.3)}


def machine_gun():
    """Pan magazine on top, a fat finned cooling jacket, folded bipod."""
    g = Gun("Machine Gun", steel=metal("steel", **STEEL), blued=metal("blued", **BLUED), wood=wood())
    g.grip("wood")
    g.butt("wood", -0.09, 0.114, "iron", 0.3, -0.026, 0.024)
    g.side("iron", [(-0.1, 0.036), (0.3, 0.036), (0.3, 0.126), (0.285, 0.134), (-0.085, 0.134), (-0.1, 0.12)], 0.056, bevel=0.004)
    for sg in (1, -1):
        g.side("blued", [(-0.07, 0.052), (0.17, 0.052), (0.17, 0.112), (-0.07, 0.112)], 0.0026, sg * 0.0288, 0.001)
    g.studs("brass", [(-0.088, 0.046), (-0.03, 0.044), (0.04, 0.044), (0.11, 0.044), (0.18, 0.044), (0.285, 0.05), (0.285, 0.116), (0.19, 0.122), (-0.06, 0.122)], 0.0276, 0.0038, 6)
    # Pan: lies flat, axis up.
    pan = Matrix.Translation((0, 0, 0.085)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    g.add(lathe([(0.13, 0.03), (0.138, 0.03), (0.14, 0.07), (0.146, 0.077), (0.158, 0.077), (0.164, 0.07), (0.166, 0.03), (0.173, 0.027), (0.174, 0.0)], 20), "blued", pan, angle=35)
    for k in range(10):
        g.add(prism([(0.034, -0.0024), (0.069, -0.0036), (0.069, 0.0036), (0.034, 0.0024)], 0.003), "steel", pan @ Matrix.Translation((0, 0, 0.1655)) @ Matrix.Rotation(math.pi / 5 * k, 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "X"))
    g.add(lathe([(0.172, 0.017), (0.178, 0.0155), (0.179, 0.0)], 12), "brass", pan, angle=35)
    # Jacket and barrel.
    g.tube("iron", [(0.296, 0.027), (0.6, 0.027), (0.604, 0.018)], 0.086, n=12)
    for i in range(13):
        f = 0.306 + i * 0.0225
        if 0.335 < f < 0.45:                                          # the front hand holds here
            continue
        g.tube("brass" if i in (0, 12) else "steel", [(f, 0.026), (f + 0.001, 0.0365), (f + 0.0075, 0.0365), (f + 0.0085, 0.026)], 0.086, n=12, angle=30)
    g.body("wood", [(0.332, 0.043, 0.099, 0.031), (0.338, 0.041, 0.1, 0.0335), (0.448, 0.041, 0.1, 0.0335), (0.454, 0.043, 0.099, 0.031)], 14, 0.85)
    g.tube("blued", [(0.6, 0.0155), (0.75, 0.0145), (0.752, 0.017), (0.76, 0.017), (0.8, 0.0255), (0.83, 0.0265), (0.832, 0.0225)], 0.086, n=14)
    g.muzzle_hole(0.832, 0.0195, 0.086)
    # Bipod folded back under the jacket.
    g.tube("iron", [(0.612, 0.0205), (0.638, 0.0205)], 0.086, n=12)
    for sg in (1, -1):
        g.add(rod([(sg * 0.014, -0.068, 0.626), (sg * 0.03, -0.044, 0.55), (sg * 0.036, -0.036, 0.462)], 0.0055, 0.005, 4, 7), "steel", angle=60)
        g.add(ball(0.0085, 0.8, 8), "iron", Matrix.Translation((sg * 0.036, -0.036, 0.46)), angle=60)
    g.cross("steel", 0.15, 0.098, [(0.026, 0.005), (0.048, 0.005), (0.049, 0.0085), (0.062, 0.0085), (0.063, 0.006)], 9)
    g.side("steel", [(-0.082, 0.13), (-0.05, 0.13), (-0.058, 0.184), (-0.072, 0.184)], 0.008, bevel=0.0014)
    g.notch("steel", -0.065, 0.182, 0.2, 0.02, 0.013)
    g.side("steel", [(0.553, 0.115), (0.58, 0.115), (0.571, 0.2), (0.565, 0.2)], 0.005, bevel=0.001)
    g.gauge(-0.035, 0.082, 0.03, 0.0155)
    g.trigger(0.034, 0.036)
    return g, {"muzzle": (0, -0.086, 0.835), "offhand_grip": (0, -0.021, 0.392)}


def pump_shotgun():
    """Trench gun: vented heat shield over the barrel, ribbed wooden slide on the tube."""
    g = Gun("Pump Action Shotgun", blued=metal("blued", **BLUED), steel=metal("steel", **STEEL), wood=wood())
    g.grip("wood", [(-0.06, -0.03, 0.0145, 0.013), (-0.054, -0.027, 0.022, 0.0172), (-0.034, -0.017, 0.0215, 0.0172), (-0.006, -0.005, 0.021, 0.0165), (0.018, 0.0, 0.025, 0.0165), (0.04, 0.0, 0.034, 0.0165)], cap=None)
    g.butt("wood", -0.03, 0.094, "iron", 0.31, -0.038, 0.022)
    g.side("blued", [(-0.05, 0.036), (0.165, 0.034), (0.17, 0.04), (0.17, 0.104), (-0.03, 0.108), (-0.05, 0.092)], 0.038, bevel=0.0045)
    g.box("bore", 0.06, 0.125, 0.07, 0.092, 0.003, 0.018, 0)
    g.box("steel", 0.064, 0.11, 0.073, 0.089, 0.004, 0.0182, 0.0006)
    g.studs("steel", [(-0.035, 0.05), (0.02, 0.046), (0.15, 0.046)], 0.0188, 0.0036, 7)
    g.tube("blued", [(0.16, 0.0145), (0.628, 0.0125), (0.63, 0.0145), (0.64, 0.0145), (0.642, 0.0125)], 0.09, n=12)
    g.muzzle_hole(0.642, 0.0098, 0.09)
    # Heat shield: a half shell over the barrel, vents along its top.
    arc = lambda f, r: [(r * math.cos(a), -(0.09 + r * math.sin(a)), f) for a in (math.pi * i / 8 for i in range(9))]
    shell = lambda f: arc(f, 0.0205) + list(reversed(arc(f, 0.0185)))
    g.add(loft([shell(0.175), shell(0.545)], True), "steel", angle=30)
    g.holes([(0.198 + i * 0.027, 0.09 + 0.0202 * math.sin(math.radians(a)), 0.0202 * math.cos(math.radians(a)), a) for i in range(13) for a in (55, 125)], 0.0048, 6)
    for f in (0.182, 0.538):
        g.body("iron", [(f - 0.005, 0.071, 0.1125, 0.0222), (f + 0.005, 0.071, 0.1125, 0.0222)], 14, 1.0)
    g.tube("blued", [(0.16, 0.0125), (0.56, 0.0125), (0.562, 0.0145), (0.576, 0.0145), (0.579, 0.011)], 0.06, n=12)
    g.body("iron", [(0.553, 0.0445, 0.106, 0.0165), (0.565, 0.0445, 0.106, 0.0165)], 12, 0.9)
    ribs = [(0.282, 0.0195), (0.287, 0.0235)] + [(0.296 + 0.0165 * i + d, 0.0235 - s) for i in range(9) for d, s in ((0.0, 0.0), (0.005, 0.0026), (0.0095, 0.0))] + [(0.446, 0.0235), (0.451, 0.0195)]
    g.tube("wood", ribs, 0.058, n=14, angle=50)
    for sg in (1, -1):
        g.box("steel", 0.165, 0.29, 0.054, 0.062, 0.003, sg * 0.0155, 0.0006)
    g.add(ball(0.0036, 1.0, 8), "brass", Matrix.Translation((0, -0.115, 0.622)), angle=60)
    g.box("iron", 0.617, 0.627, 0.101, 0.113, 0.005, bevel=0.0008)
    g.notch("steel", 0.0, 0.103, 0.119, 0.014, 0.012)
    g.gauge(-0.005, 0.074, 0.0192, 0.0125)
    g.trigger(0.034, 0.034, "blued")
    return g, {"muzzle": (0, -0.09, 0.645), "offhand_grip": (0, -0.018, 0.366)}


def double_shotgun():
    """Side-hammer double: banded barrels, engraved plates, a brass bead."""
    g = Gun("Loaded Shotgun", blued=metal("blued", **BLUED), steel=metal("steel", **NICKEL), wood=wood(kind=CHERRY))
    g.grip("wood", [(-0.06, -0.03, 0.0145, 0.013), (-0.054, -0.027, 0.022, 0.0172), (-0.034, -0.017, 0.0215, 0.0172), (-0.006, -0.005, 0.021, 0.0165), (0.018, 0.0, 0.025, 0.0165), (0.04, 0.0, 0.034, 0.0165)], cap=None)
    g.butt("wood", -0.02, 0.092, "brass", 0.31, -0.038, 0.022)
    g.side("steel", [(-0.045, 0.038), (0.12, 0.034), (0.128, 0.04), (0.128, 0.09), (0.118, 0.1), (0.02, 0.104), (-0.045, 0.088)], 0.04, bevel=0.004)
    for sg in (1, -1):
        g.side("steel", [(-0.052, 0.056), (0.0, 0.048), (0.07, 0.05), (0.092, 0.066), (0.07, 0.084), (-0.02, 0.082), (-0.052, 0.07)], 0.003, sg * 0.0212, 0.001)
        if sg > 0:                                                    # the gauge takes this spot on the left
            g.side("brass", [(0.03, 0.057), (0.066, 0.058), (0.078, 0.067), (0.066, 0.077), (0.03, 0.076), (0.022, 0.067)], 0.0016, sg * 0.0232, 0.0005)
        # Hammer standing off its plate.
        g.side("blued", [(-0.012, 0.074), (0.004, 0.074), (0.006, 0.092), (-0.004, 0.106), (-0.022, 0.116), (-0.03, 0.111), (-0.016, 0.1), (-0.01, 0.09)], 0.0065, sg * 0.0256, 0.0012)
        g.tube("blued", [(0.115, 0.0165), (0.135, 0.0165), (0.2, 0.0148), (0.612, 0.0135), (0.614, 0.0118)], 0.083, sg * 0.0158, 12)
        g.muzzle_hole(0.614, 0.0102, 0.083, sg * 0.0158)
    g.studs("brass", [(-0.004, 0.08)], 0.0288, 0.0034)
    g.studs("iron", [(-0.04, 0.0625), (0.11, 0.048)], 0.0212, 0.0036, 7)
    g.box("blued", 0.125, 0.608, 0.092, 0.0985, 0.0085, bevel=0.0012)
    for f, m in ((0.44, "brass"), (0.585, "iron")):
        g.body(m, [(f - 0.006, 0.0665, 0.1005, 0.0315), (f + 0.006, 0.0665, 0.1005, 0.0315)], 16, 0.62)
    g.body("wood", [(0.13, 0.038, 0.08, 0.0225), (0.14, 0.036, 0.082, 0.0255), (0.3, 0.043, 0.082, 0.0245), (0.375, 0.056, 0.08, 0.0195), (0.388, 0.063, 0.079, 0.0135)], 14, 0.8)
    g.studs("brass", [(0.26, 0.055)], 0.0236, 0.0042, 8)
    g.side("blued", [(-0.03, 0.098), (0.03, 0.103), (0.03, 0.109), (-0.026, 0.107)], 0.01, bevel=0.0015)
    g.post("iron", 0.596, 0.096, 0.112, 0.005, 0.01)
    g.add(ball(0.004, 1.0, 8), "brass", Matrix.Translation((0, -0.115, 0.596)), angle=60)
    g.gauge(0.05, 0.067, 0.0228, 0.0115)
    g.trigger(0.034, 0.034, "blued")
    return g, {"muzzle": (0, -0.083, 0.617), "offhand_grip": (0, -0.02, 0.27)}


GUNS = {"service_pistol": service_pistol, "revolver": revolver, "machine_pistol": machine_pistol, "smg": smg, "battle_rifle": battle_rifle,
        "bolt_rifle": bolt_rifle, "lever_rifle": lever_rifle, "machine_gun": machine_gun, "pump_shotgun": pump_shotgun, "double_shotgun": double_shotgun}

_review = gs.review


def review(gun, folder, views=()):
    gun.root.matrix_world = TURN
    bpy.context.view_layer.update()
    _review(gun, folder, views)


gs.review = review

if __name__ == "__main__":
    gs.main(GUNS, lambda key: "pistol" if "pistol" in key or key == "revolver" else "rifle")
