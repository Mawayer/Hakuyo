"""blender -b -P build.py -- <id> [preview only: clip names]   -> ../stage/npcs/<id>.glb + ../qa/<id>_clips.png"""
import sys, os; H0 = os.path.dirname(os.path.abspath(__file__)); os.chdir(H0); sys.path.insert(0, H0)
from rigkit import *
from cast import CAST
import sets, people
a = sys.argv[sys.argv.index('--')+1:]; n = a[0]; OUT = os.path.abspath('../stage/npcs')+os.sep
h, head, tris = CAST[n]
if n == 'sets':
    pass
c = Char(f'meshy/{n}_rig.glb', h, head, 0, n, tris); c.atlas(OUT+f'tex/{n}.png')
getattr(people, n)(c)
g = sets.SETS_OF[n](); pal = material('sets', OUT+'tex/sets.png'); me = g.mesh({k: i for i, k in enumerate(SETS)}, sheet=True); me.materials.append(pal)
print('##', n, 'near/far', c.tris, 'set', g.tris(), 'clips', [(k[0], k[1]) for k in c.clips])
c.export(OUT+n+'.glb')
for o in list(bpy.data.objects): o.select_set(False)
ob = bpy.data.objects.new(n+'_set', me); bpy.context.collection.objects.link(ob); ob.select_set(True); bpy.context.view_layer.objects.active = ob
bpy.ops.export_scene.gltf(filepath=OUT+n+'_set.glb', export_format='GLB', use_selection=True, export_image_format='NONE', export_animations=False)
bpy.data.objects.remove(ob)
sheet(c, os.path.abspath(f'../qa/{n}_clips.png'), [me], only=a[1:] or None)
