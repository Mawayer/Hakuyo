"""blender -b -P setonly.py : re-export every set piece (fast, no characters)"""
import sys, os; H0 = os.path.dirname(os.path.abspath(__file__)); os.chdir(H0); sys.path.insert(0, H0)
from rigkit import *
import sets
OUT = os.path.abspath('../stage/npcs')+os.sep; bpy.ops.wm.read_factory_settings(use_empty=True); pal = material('sets', OUT+'tex/sets.png')
for n, f in sets.SETS_OF.items():
    g = f(); me = g.mesh({k: i for i, k in enumerate(SETS)}, sheet=True); me.materials.append(pal)
    ob = bpy.data.objects.new(n+'_set', me); bpy.context.collection.objects.link(ob)
    for o in bpy.data.objects: o.select_set(o == ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=OUT+n+'_set.glb', export_format='GLB', use_selection=True, export_image_format='NONE', export_animations=False); print('##', n, g.tris())
