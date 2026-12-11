# Prints the dome of the burrower as YAML parts.
#  - `dome`: one ellipsoid whose plates are painted on it, one paint layer a plate (a box through the surface,
#    stood on a corner), from the rear forwards, so that each plate overlaps the one behind it and shows its
#    pointed rear end.
#  - `skirt_L`: real pointed tips along the lower edge of the dome: the jagged hem over the belly.
import math, sys
C = (0.0, 0.70, -0.06)      # dome centre
R = (0.60, 0.74, 0.68)      # dome radii
HEM_N = (0.0, -1.0, 0.30)   # the hem: a plane, lower at the rear
HEM_AT = -0.44
SHAPE = sys.argv[1] if len(sys.argv) > 1 else "box"
def pt(alpha, phi, k=1.0):
    a, f = math.radians(alpha), math.radians(phi)
    return (C[0] + k*R[0]*math.sin(a)*math.sin(f), C[1] + k*R[1]*math.sin(a)*math.cos(f), C[2] + k*R[2]*math.cos(a))
def normal(p):
    n = [(p[i]-C[i])/(R[i]**2) for i in range(3)]
    l = math.sqrt(sum(x*x for x in n)); return [x/l for x in n]
def f(v): return "[" + ", ".join("%.3f" % x for x in v) + "]"
rows = [  # phi, alphas, half size
  (0,  [30, 68, 106, 144], 0.30),
  (50, [49, 87, 125, 160], 0.30),
  (95, [30, 68, 106, 144], 0.30),
]
plates = []
for ri, (phi, alphas, rad) in enumerate(rows):
    for ci, al in enumerate(alphas):
        plates.append((al, ri, ci, phi, rad))
plates.sort(key=lambda t: (-t[0], -t[1]))      # rear first; at the same place the lower row first
def prim(p, rad):
    if SHAPE == "sphere":
        return "{sphere: {c: %s, r: %.2f}}" % (f(p), rad * 1.1)
    n = normal(p)
    q = [p[i] + n[i] for i in range(3)]
    return "{box: {c: %s, half: [%.2f, %.2f, 0.30], align: [%s, %s], rot: [0, 0, 0.7854]}}" % (f(p), rad, rad, f(p), f(q))
out = ["  dome:", "    material: armor", "    space: body", "    prims:",
       "      - ellipsoid: {c: %s, r: %s}" % (f(C), f(R)),
       "    cut:", "      - plane: {n: %s, at: %.2f}" % (f(HEM_N), HEM_AT), "    paint:"]
for al, ri, ci, phi, rad in plates:
    p = pt(al, phi)
    mat = "armor" if (ri + ci) % 2 == 0 else "armor_b"
    out.append("      - material: %s" % mat)
    out.append("        edge: true")
    if phi == 0:
        out.append("        prims: [%s]" % prim(p, rad))
    else:
        q = (-p[0], p[1], p[2])
        out.append("        prims: [%s, %s]" % (prim(p, rad), prim(q, rad)))
# the hem: where the plane meets the dome, at some places along the body
nl = math.sqrt(sum(x*x for x in HEM_N)); hn = [x/nl for x in HEM_N]
out += ["  skirt_L:", "    material: armor", "    space: body", "    prims:"]
for z in (0.30, 0.02, -0.26, -0.50):
    y = (HEM_AT - hn[2]*z) / hn[1]          # on the plane
    k = 1.0 - ((y - C[1])/R[1])**2 - ((z - C[2])/R[2])**2
    x = R[0]*math.sqrt(max(k, 0.0))
    a = (x - 0.04, y + 0.06, z + 0.04)
    b = (x + 0.02, y - 0.17, z - 0.12)
    out.append("      - cone: {a: %s, b: %s, r: [0.14, 0.04]}" % (f(a), f(b)))
print("\n".join(out))
