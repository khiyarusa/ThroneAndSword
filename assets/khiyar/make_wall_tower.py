#!/usr/bin/env python3
"""Procedural royal wall + tower, original geometry by Khiyar.
Writes wall_tower.obj + wall_tower.mtl next to this script.
Units: metres. Y-up. No external assets."""
import math, os

verts, faces = [], []  # faces: (material, [indices])

def box(cx, cy, cz, sx, sy, sz, mat):
    x0, x1 = cx - sx/2, cx + sx/2
    y0, y1 = cy - sy/2, cy + sy/2
    z0, z1 = cz - sz/2, cz + sz/2
    base = len(verts)
    verts.extend([(x0,y0,z0),(x1,y0,z0),(x1,y1,z0),(x0,y1,z0),
              (x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)])
    quads = [(0,1,2,3),(5,4,7,6),(4,0,3,7),(1,5,6,2),(3,2,6,7),(4,5,1,0)]
    for q in quads:
        faces.append((mat, [base+i+1 for i in q]))

def cylinder(cx, cy, cz, r, h, mat, seg=16):
    base = len(verts)
    for i in range(seg):
        a = 2*math.pi*i/seg
        verts.append((cx + r*math.cos(a), cy - h/2, cz + r*math.sin(a)))
    for i in range(seg):
        a = 2*math.pi*i/seg
        verts.append((cx + r*math.cos(a), cy + h/2, cz + r*math.sin(a)))
    for i in range(seg):
        j = (i+1) % seg
        faces.append((mat, [base+i+1, base+j+1, base+seg+j+1, base+seg+i+1]))
    faces.append((mat, [base+seg+i+1 for i in range(seg)]))

def cone(cx, cy, cz, r, h, mat, seg=16):
    base = len(verts)
    for i in range(seg):
        a = 2*math.pi*i/seg
        verts.append((cx + r*math.cos(a), cy - h/2, cz + r*math.sin(a)))
    verts.append((cx, cy + h/2, cz))
    for i in range(seg):
        j = (i+1) % seg
        faces.append((mat, [base+i+1, base+j+1, base+seg+1]))

# wall run
box(0, 2.0, 0, 12, 4, 1.6, "stone")
box(0, 4.25, 0, 12.4, 0.5, 2.0, "stone_dark")
for i in range(12):  # crenellations
    box(-5.5 + i, 4.9, 0.7, 0.6, 0.8, 0.4, "stone")
# gate
box(0, 1.5, 0.85, 2.4, 3.0, 0.2, "wood")
box(0, 3.2, 0.9, 3.0, 0.5, 0.3, "gold")
# towers
for x in (-6.5, 6.5):
    cylinder(x, 3.5, 0, 1.6, 7.0, "stone")
    cylinder(x, 7.25, 0, 1.85, 0.5, "stone_dark")
    cone(x, 8.75, 0, 1.9, 2.5, "turquoise")
    box(x, 5.2, 1.55, 0.35, 0.9, 0.15, "dark")  # arrow slit

here = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(here, "wall_tower.mtl"), "w") as f:
    for name, rgb in [("stone",(0.62,0.55,0.45)),("stone_dark",(0.45,0.40,0.33)),
                      ("wood",(0.35,0.22,0.12)),("gold",(0.83,0.65,0.25)),
                      ("turquoise",(0.15,0.55,0.55)),("dark",(0.08,0.08,0.08))]:
        f.write(f"newmtl {name}\nKd {rgb[0]} {rgb[1]} {rgb[2]}\n\n")
with open(os.path.join(here, "wall_tower.obj"), "w") as f:
    f.write("# Royal wall and tower, original procedural geometry by Khiyar\nmtllib wall_tower.mtl\n")
    for v in verts:
        f.write(f"v {v[0]:.3f} {v[1]:.3f} {v[2]:.3f}\n")
    cur = None
    for mat, idx in faces:
        if mat != cur:
            f.write(f"usemtl {mat}\n"); cur = mat
        f.write("f " + " ".join(str(i) for i in idx) + "\n")
print(f"verts={len(verts)} faces={len(faces)}")
