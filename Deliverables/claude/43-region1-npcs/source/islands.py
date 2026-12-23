"""List loose mesh scraps per character: blender -b -P islands.py"""
import sys, os; H0 = os.path.dirname(os.path.abspath(__file__)); os.chdir(H0); sys.path.insert(0, H0)
from rigkit import *
from cast import CAST
import bmesh
for n, (h, head, tris) in CAST.items():
    c = Char(f'meshy/{n}_rig.glb', h, head, 0, n, tris); bm = bmesh.new(); bm.from_mesh(c.mesh.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    todo = set(bm.verts); out = []
    while todo:
        st = [todo.pop()]; isl = []
        while st:
            v = st.pop(); isl.append(v)
            for e in v.link_edges:
                w = e.other_vert(v)
                if w in todo: todo.remove(w); st.append(w)
        p = np.array([v.co for v in isl]); f = {f for v in isl for f in v.link_faces}
        if len(f) < 60: out.append((len(f), [round(float(a), 2) for a in p.mean(0)], [round(float(a), 2) for a in np.ptp(p, 0)]))
    print('##', n, 'tall', round(c.H, 2), 'arm', {b: [round(a, 2) for a in c.head[b]] for b in ('LeftArm', 'LeftForeArm', 'LeftHand', 'Head')}, sorted(out, key=lambda q: q[0])[:14])
