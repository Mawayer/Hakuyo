"""Builds the game pike (assets/props/pike/pike.glb) from the raw Meshy download.

Run headless (Blender 5.2), from the project folder:
  & "C:\\Program Files\\Blender Foundation\\Blender 5.2\\blender.exe" --background --factory-startup --python tools/prop_cleanup/build_pike.py

Source: assets/props/pike/source/pike_v1.glb (Meshy image-to-3d 01a25755-9820-70d9-9b34-905ca259471c,
2,734 tris, 2048^2 texture, a two-handed staff balance: the crimson grip wrap sits in the middle).
What this does, in Blender's Z-up space (glTF +Y = Blender +Z = the shaft, tip up):
  1. weld duplicate vertices, drop tiny loose specks (the tassel stays), fix normals;
  2. shorten the plain wooden shaft between the butt collar and the grip wrap, so the hand
     (on the lower half of the wrap) sits about a third of the way up from the butt: a
     one-handed balance, two thirds in front of the hand;
  3. thicken the shaft (everything below the head) so the curled hand closes on it;
  4. put the origin at the hand, scale to 1.0 long (like sword.glb; assets.cfg "size" sets
     the length in the game), tip at +0.67, butt at -0.33;
  5. decimate to about 2,200 triangles, texture down to 512^2, export one material.
"""
import bpy
import bmesh
import os
import sys
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "assets", "props", "pike", "source", "pike_v1.glb")
OUT = os.path.join(ROOT, "assets", "props", "pike", "pike.glb")

# raw-model heights (Blender Z, metres of the 0.952-long source), read from front renders
CUT_LO = -0.355     # plain wood starts above the butt collar
CUT_HI = -0.105     # plain wood ends below the grip wrap's lower collar
GRIP_Z = -0.050     # the hand: lower half of the crimson wrap
HEAD_Z = 0.180      # below this the shaft is thickened (the head keeps its shape)
REAR_SHARE = 0.33   # part of the length behind the hand
THICKEN = 1.20
TARGET_TRIS = 2200
TEX = 512


def log(msg):
    print("[build_pike] " + msg)


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
for o in bpy.context.scene.objects:
    o.select_set(o in meshes)
bpy.context.view_layer.objects.active = meshes[0]
if len(meshes) > 1:
    bpy.ops.object.join()
obj = bpy.context.view_layer.objects.active
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for o in list(bpy.context.scene.objects):
    if o != obj:
        bpy.data.objects.remove(o, do_unlink=True)
obj.name = "pike"
me = obj.data
me.name = "pike"

# ---- 1. clean
bm = bmesh.new()
bm.from_mesh(me)
before = len(bm.verts)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
bm.faces.ensure_lookup_table()
seen = set()
removed = 0
for f in bm.faces:
    if f.index in seen:
        continue
    island = []
    stack = [f]
    seen.add(f.index)
    while stack:
        g = stack.pop()
        island.append(g)
        for e in g.edges:
            for h in e.link_faces:
                if h.index not in seen:
                    seen.add(h.index)
                    stack.append(h)
    pts = [v.co for g in island for v in g.verts]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    if len(island) < 8 and (hi - lo).length < 0.015:
        bmesh.ops.delete(bm, geom=island, context="FACES")
        removed += 1
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
log("welded %d -> %d verts, removed %d specks" % (before, len(bm.verts), removed))

# ---- 2. shorten the lower shaft so the grip sits at REAR_SHARE from the butt
z_min = min(v.co.z for v in bm.verts)
z_max = max(v.co.z for v in bm.verts)
front = z_max - GRIP_Z
rear_now = GRIP_Z - z_min
rear_want = front * REAR_SHARE / (1.0 - REAR_SHARE)
cut = rear_now - rear_want
span = CUT_HI - CUT_LO
assert 0.0 < cut < span * 0.8, "cut %.3f does not fit the plain shaft (%.3f)" % (cut, span)
k = (span - cut) / span
for v in bm.verts:
    z = v.co.z
    if z <= CUT_LO:
        v.co.z = z + cut
    elif z < CUT_HI:
        v.co.z = CUT_HI - (CUT_HI - z) * k
log("lower shaft %.3f -> %.3f (cut %.3f)" % (span, span - cut, cut))

# ---- 3. thicken the shaft (x/y about the axis), fading out into the head
for v in bm.verts:
    if v.co.z < HEAD_Z:
        f = THICKEN if v.co.z < HEAD_Z - 0.04 else 1.0 + (THICKEN - 1.0) * (HEAD_Z - v.co.z) / 0.04
        v.co.x *= f
        v.co.y *= f

# ---- 4. origin at the hand, 1.0 long along +Z
z_min = min(v.co.z for v in bm.verts)
z_max = max(v.co.z for v in bm.verts)
s = 1.0 / (z_max - z_min)
for v in bm.verts:
    v.co = Vector((v.co.x * s, v.co.y * s, (v.co.z - GRIP_Z) * s))
bm.to_mesh(me)
bm.free()
me.update()

# ---- 5. decimate, texture, export
me.calc_loop_triangles()
tris = len(me.loop_triangles)
if tris > TARGET_TRIS:
    mod = obj.modifiers.new("dec", "DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = TARGET_TRIS / tris
    mod.use_collapse_triangulate = True
    mod.delimit = {"UV"}
    bpy.ops.object.modifier_apply(modifier=mod.name)
for mat in me.materials:
    if mat is None or mat.node_tree is None:
        continue
    for n in mat.node_tree.nodes:
        if n.type == "TEX_IMAGE" and n.image:
            n.image.scale(TEX, TEX)
            n.image.name = "pike"
        if n.type == "BSDF_PRINCIPLED":
            n.inputs["Metallic"].default_value = 0.0
            n.inputs["Roughness"].default_value = 1.0
    mat.name = "pike"
me.calc_loop_triangles()
bb = [Vector(c) for c in obj.bound_box]
log("tris %d verts %d materials %d" % (len(me.loop_triangles), len(me.vertices), len(me.materials)))
log("bounds z %.3f..%.3f  x %.3f..%.3f  y %.3f..%.3f" % (
    min(p.z for p in bb), max(p.z for p in bb), min(p.x for p in bb), max(p.x for p in bb),
    min(p.y for p in bb), max(p.y for p in bb)))
bpy.ops.export_scene.gltf(
    filepath=OUT, export_format="GLB", export_yup=True, use_selection=False,
    export_texcoords=True, export_normals=True, export_tangents=False,
    export_materials="EXPORT", export_animations=False, export_skins=False,
    export_image_format="AUTO")
log("wrote %s (%.0f KB)" % (OUT, os.path.getsize(OUT) / 1024.0))
sys.exit(0)
