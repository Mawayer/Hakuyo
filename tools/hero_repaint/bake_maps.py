# Blender (headless): for every texel of hero.glb's 1024 base-colour texture, bakes the rest-pose
# position, normal and dominant bone of the surface it covers into numpy maps for repaint.py.
#   blender -b --factory-startup -P bake_maps.py -- <hero.glb> <maps_dir>
import bpy, sys, os, json
import numpy as np

argv = sys.argv[sys.argv.index("--") + 1:]
glb, out = argv[0], argv[1]
os.makedirs(out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)

arm = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
arm.data.pose_position = 'REST'
bpy.context.view_layer.update()
meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH' and len(o.vertex_groups) > 0]
print("meshes", [m.name for m in meshes], "bones", len(arm.data.bones))
bone_names = [b.name for b in arm.data.bones]

S = 1024
pos = np.full((S, S, 3), np.nan, np.float32)
nrm = np.zeros((S, S, 3), np.float32)
bone = np.full((S, S), -1, np.int16)
info = {}
for ob in meshes:
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    me = ev.to_mesh()
    me.calc_loop_triangles()
    mw = np.array(ob.matrix_world)
    nv = len(me.vertices)
    co = np.array([v.co for v in me.vertices], np.float64)
    co = (np.c_[co, np.ones(nv)] @ mw.T)[:, :3]
    vn = np.array([v.normal for v in me.vertices], np.float64) @ mw[:3, :3].T
    # dominant bone per vertex
    gi = {g.index: g.name for g in ob.vertex_groups}
    vb = np.full(nv, -1, np.int32)
    for v in me.vertices:
        if v.groups:
            g = max(v.groups, key=lambda g: g.weight)
            n = gi.get(g.group)
            vb[v.index] = bone_names.index(n) if n in bone_names else -1
    uvl = me.uv_layers.active.data
    zb = np.full((S, S), -1e9)
    for t in me.loop_triangles:
        uv = np.array([uvl[l].uv for l in t.loops], np.float64)
        px = uv[:, 0] * S - 0.5
        py = (1.0 - uv[:, 1]) * S - 0.5
        x0, x1 = int(np.floor(px.min())) - 1, int(np.ceil(px.max())) + 1
        y0, y1 = int(np.floor(py.min())) - 1, int(np.ceil(py.max())) + 1
        x0, y0 = max(x0, 0), max(y0, 0)
        x1, y1 = min(x1, S - 1), min(y1, S - 1)
        if x1 < x0 or y1 < y0:
            continue
        xs, ys = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        d = (py[1] - py[2]) * (px[0] - px[2]) + (px[2] - px[1]) * (py[0] - py[2])
        if abs(d) < 1e-12:
            continue
        a = ((py[1] - py[2]) * (xs - px[2]) + (px[2] - px[1]) * (ys - py[2])) / d
        b = ((py[2] - py[0]) * (xs - px[2]) + (px[0] - px[2]) * (ys - py[2])) / d
        c = 1 - a - b
        e = -0.6 / max(1.0, np.sqrt(abs(d)))  # a little dilation so edge texels are covered
        m = (a >= e) & (b >= e) & (c >= e)
        if not m.any():
            continue
        vi = list(t.vertices)
        P = a[..., None] * co[vi[0]] + b[..., None] * co[vi[1]] + c[..., None] * co[vi[2]]
        N = a[..., None] * vn[vi[0]] + b[..., None] * vn[vi[1]] + c[..., None] * vn[vi[2]]
        w = np.array([a, b, c])
        bsel = np.array(vb[vi])[np.argmax(w, axis=0)]
        yy, xx = ys[m], xs[m]
        inside = np.minimum(np.minimum(a, b), c)[m]
        keep = inside > zb[yy, xx]  # prefer the triangle the texel is most inside
        yy, xx = yy[keep], xx[keep]
        zb[yy, xx] = inside[keep]
        pos[yy, xx] = P[m][keep]
        nrm[yy, xx] = N[m][keep]
        bone[yy, xx] = bsel[m][keep]
    info[ob.name] = {"verts": nv, "tris": len(me.loop_triangles), "bbox_min": co.min(0).tolist(), "bbox_max": co.max(0).tolist()}
    ev.to_mesh_clear()

np.save(os.path.join(out, "pos.npy"), pos)
np.save(os.path.join(out, "nrm.npy"), nrm)
np.save(os.path.join(out, "bone.npy"), bone)
info["bones"] = bone_names
info["bone_heads"] = {b.name: list(arm.matrix_world @ b.head_local) for b in arm.data.bones}
json.dump(info, open(os.path.join(out, "info.json"), "w"), indent=1)
print("done", info.keys())
