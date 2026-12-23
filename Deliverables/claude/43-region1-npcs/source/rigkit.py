"""Pack 43 rig kit: rest-pose edits, props, detail levels and a small key-pose solver.
Blender space: character faces -Y, its left is +X, Z up. Metres."""
import bpy, math
import numpy as np
from mathutils import Matrix, Vector, Quaternion, Euler

FPS = 30
SW = 16            # swatches in the palette strip
STRIP = 96/1024    # strip height at the bottom of the 1024 atlas
from swatches import BODY, SETS

def V(*a): return Vector(a)

# ---------------------------------------------------------------- load + rest edits
class Char:
    def __init__(s, path, height, head=1.22, lift=.0, name=None, tris=None):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.render.fps = FPS
        bpy.ops.import_scene.gltf(filepath=path)
        s.arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
        s.mesh = next(o for o in bpy.data.objects if o.type == 'MESH' and o.vertex_groups)
        for o in list(bpy.data.objects):
            if o not in (s.arm, s.mesh): bpy.data.objects.remove(o)
        s.arm.animation_data_clear()
        for a in list(bpy.data.actions): bpy.data.actions.remove(a)
        for p in s.arm.pose.bones: p.matrix_basis.identity(); p.custom_shape = None
        bpy.context.view_layer.update()
        # bake every object transform into the data
        mw = s.mesh.matrix_world.copy(); aw = s.arm.matrix_world.copy()
        s.mesh.parent = None
        s.mesh.data.transform(mw); s.mesh.matrix_world = Matrix()
        s.arm.data.transform(aw); s.arm.matrix_world = Matrix()
        s.name = name
        hv = s.mesh.vertex_groups.get('Head')                     # free the two spare head bones for props
        for n in ('head_end', 'headfront'):
            vg = s.mesh.vertex_groups.get(n)
            if not vg: continue
            for v in s.mesh.data.vertices:
                for q in v.groups:
                    if q.group == vg.index and q.weight > 0: hv.add([v.index], q.weight, 'ADD')
            s.mesh.vertex_groups.remove(vg)
        s.mesh.name = name; s.mesh.data.name = name; s.arm.name = 'rig'
        if tris: s.decimate(s.mesh, tris)
        s.scale_head(head, lift)
        zs = [v.co.z for v in s.mesh.data.vertices]
        hx = s.arm.data.bones['Hips'].matrix_local.to_translation()
        k = height/(max(zs)-min(zs)); m = Matrix.Scale(k, 4) @ Matrix.Translation((-hx.x, -hx.y, -min(zs)))
        s.mesh.data.transform(m); s.arm.data.transform(m)
        s.H = height
        s.props = []
        s.refresh()

    def refresh(s):
        s.rest = {b.name: b.matrix_local.copy() for b in s.arm.data.bones}
        s.head = {k: m.to_translation() for k, m in s.rest.items()}
        s.par = {b.name: (b.parent.name if b.parent else None) for b in s.arm.data.bones}
        s.order = [b.name for b in s.arm.data.bones]   # parents first

    def decimate(s, ob, tris):
        n = sum(len(p.vertices)-2 for p in ob.data.polygons)
        bpy.context.view_layer.objects.active = ob
        for o in bpy.data.objects: o.select_set(o == ob)
        # weld so the collapse can cross UV seams, then restore nothing: loops keep their UVs
        import bmesh
        bm = bmesh.new(); bm.from_mesh(ob.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bm.to_mesh(ob.data); bm.free()
        d = ob.modifiers.new('d', 'DECIMATE'); d.ratio = min(1, tris/n); d.use_collapse_triangulate = True
        while ob.modifiers.find('d') > 0: bpy.ops.object.modifier_move_up(modifier='d')
        bpy.ops.object.modifier_apply(modifier='d')

    def weights(s, names):
        ids = {s.mesh.vertex_groups[n].index for n in names if n in s.mesh.vertex_groups}
        return np.array([sum(g.weight for g in v.groups if g.group in ids) for v in s.mesh.data.vertices])

    def scale_head(s, k, lift):
        c = s.arm.data.bones['Head'].matrix_local.to_translation()
        w = s.weights(['Head', 'head_end', 'headfront'])
        up = Vector((0, 0, lift))
        for v, a in zip(s.mesh.data.vertices, w): v.co = v.co.lerp(c+(v.co-c)*k+up, a)
        bpy.context.view_layer.objects.active = s.arm
        bpy.ops.object.mode_set(mode='EDIT')
        for n in ('head_end', 'headfront'):
            b = s.arm.data.edit_bones.get(n)
            if b:
                d = (b.head-c)*(k-1)+up; b.head += d; b.tail += d
        bpy.ops.object.mode_set(mode='OBJECT')

    # hand frame in rest pose: origin mid palm, d = towards the fingers, f = towards the thumb (forward), n = out of the palm
    def hand(s, side):
        if getattr(s, 'bare', None): return s.bare[side]      # measured before tools were joined to the hand
        S = 'Left' if side > 0 else 'Right'
        w = s.weights([S+'Hand']); o = s.head[S+'Hand']; e = s.head[S+'ForeArm']
        pts = np.array([v.co for v in s.mesh.data.vertices])[w > .6]
        far = pts[np.argsort(-np.linalg.norm(pts-np.array(o), axis=1))[:6]].mean(0)
        d = (Vector(far)-o); L = d.length; d.normalize()
        f = V(0, -1, 0); f = (f-d*f.dot(d)).normalized()
        n = d.cross(f)*(1 if side > 0 else -1)
        if n.z > 0: n = -n
        return o, d, f, n, L

    def curl(s, side, deg, start=.42):
        """Bend the fingers into the palm; no finger bones needed."""
        o, d, f, n, L = s.hand(side)
        w = s.weights([('Left' if side > 0 else 'Right')+'Hand'])
        x0 = L*start; span = L-x0; tot = math.radians(deg); r = span/max(tot, .01)
        for v, a in zip(s.mesh.data.vertices, w):
            if a < .5: continue
            p = v.co-o; x = p.dot(d)
            if x <= x0: continue
            y = p.dot(n); z = p.dot(f); t = (x-x0)/span*tot
            v.co = o+d*(x0+(r-y)*math.sin(t))+n*(r-(r-y)*math.cos(t))+f*z*(1-.12*t/max(tot, .01))

    # ------------------------------------------------------------ atlas
    def atlas(s, png):
        """Shrink the body UVs above the prop strip and use the 1024 atlas made by atlas.py."""
        for l in s.mesh.data.uv_layers.active.data: l.uv = (l.uv[0], STRIP+l.uv[1]*(1-STRIP))
        s.sw = {k: i for i, k in enumerate(BODY)}
        s.mat = material(s.name, png); s.mesh.data.materials.clear(); s.mesh.data.materials.append(s.mat)

    def add(s, g, bone, xf):
        """Attach geometry g (Geo) to one bone, placed by matrix xf in rest space."""
        me = g.mesh(s.sw, xf); ob = bpy.data.objects.new('p', me); bpy.context.collection.objects.link(ob)
        me.materials.append(s.mat)
        if isinstance(bone, str): ob.vertex_groups.new(name=bone).add(range(len(me.vertices)), 1, 'REPLACE')
        else:
            for i, v in enumerate(me.vertices):
                for b, w in bone(v.co).items():
                    (ob.vertex_groups.get(b) or ob.vertex_groups.new(name=b)).add([i], w, 'REPLACE')
        s.props.append(ob)

    def finish(s, lod):
        """Join the props, build the far mesh, bind both."""
        s.bare = {1: s.hand(1), -1: s.hand(-1)}
        for o in bpy.data.objects: o.select_set(False)
        for o in s.props+[s.mesh]: o.select_set(True)
        bpy.context.view_layer.objects.active = s.mesh
        if s.props: bpy.ops.object.join()
        for m in list(s.mesh.modifiers): s.mesh.modifiers.remove(m)
        for p in s.mesh.data.polygons: p.use_smooth = True
        far = s.mesh.copy(); far.data = s.mesh.data.copy(); bpy.context.collection.objects.link(far)
        s.decimate(far, lod); far.name = far.data.name = s.name+'_far'
        for o in (s.mesh, far):
            o.parent = s.arm; m = o.modifiers.new('Armature', 'ARMATURE'); m.object = s.arm
        s.far = far; s.refresh()
        s.tris = [sum(len(p.vertices)-2 for p in o.data.polygons) for o in (s.mesh, far)]

    # ------------------------------------------------------------ solver
    def solve(s, c):
        """c: dict of control values -> {bone: basis matrix}"""
        H = s.H; Q = {}; P = {}; G = {}; g = c.get
        def rot(e): # pitch (+ = forward), yaw (+ = to its left), roll (+ = lean to its left)
            return (Matrix.Rotation(math.radians(e[1]), 3, 'Z') @ Matrix.Rotation(math.radians(e[0]), 3, 'X') @ Matrix.Rotation(math.radians(e[2]), 3, 'Y'))
        def place(b, q, pos=None, sc=1):
            p = s.par[b]
            if pos is None: pos = P[p]+Q[p]@(s.head[b]-s.head[p])
            Q[b] = q; P[b] = pos
            G[b] = Matrix.Translation(pos) @ (q@s.rest[b].to_3x3()).to_4x4() @ Matrix.Scale(sc, 4)
        hp = g('hips', (0, 0, 0)); I = Matrix.Identity(3)
        place('Hips', rot(g('hiprot', (0, 0, 0))), s.head['Hips']+V(hp[0], -hp[1], hp[2])*H)
        sp = g('spine', (0, 0, 0)); br = g('breath', 0)
        chain = [('Spine02', .3), ('Spine01', .35), ('Spine', .35)]
        prev = 'Hips'
        for b, k in chain:
            place(b, Q[prev]@rot([a*k for a in sp])@rot((-br*1.3*k, 0, 0))); prev = b
        nk = g('neck', (0, 0, 0)); hd = g('head', (0, 0, 0))
        place('neck', Q['Spine']@rot([a*.35+b*.4 for a, b in zip(hd, nk)]))
        place('Head', Q['neck']@rot([a*.65+b*.6 for a, b in zip(hd, nk)]))
        for sd, S, K in ((1, 'Left', 'L'), (-1, 'Right', 'R')):
            sh = g(K+'sh', (0, 0))     # shoulder: up, forward (degrees)
            place(S+'Shoulder', Q['Spine']@Matrix.Rotation(math.radians(-sd*(sh[0]+br*2)), 3, 'Y')@Matrix.Rotation(math.radians(-sd*sh[1]), 3, 'Z'))
            U, F, N = S+'Arm', S+'ForeArm', S+'Hand'
            o = P[S+'Shoulder']+Q[S+'Shoulder']@(s.head[U]-s.head[S+'Shoulder'])
            t = g(K, (.22, .12, -.93)); space = g(K+'w', 0)
            # hand target: out, forward, up from the shoulder joint, in arm lengths; w = 1 is world space (planted)
            loc = s.head[U]+V(sd*t[0], -t[1], t[2])*((s.head[F]-s.head[U]).length+(s.head[N]-s.head[F]).length)
            body = P['Spine']+Q['Spine']@(loc-s.head['Spine'])
            T = body.lerp(loc, space)
            a = (s.head[F]-s.head[U]).length; b = (s.head[N]-s.head[F]).length
            v = T-o; L = min(max(v.length, abs(a-b)+.02*H), (a+b)*.995); v.normalize(); T = o+v*L
            pol = g(K+'e', (.5, -1, -.35)); pl = Q['Spine']@V(sd*pol[0], -pol[1], pol[2]); pl = (pl-v*pl.dot(v)).normalized()
            x = (a*a-b*b+L*L)/(2*L); y = math.sqrt(max(a*a-x*x, 0)); E = o+v*x+pl*y
            back = V(0, 1, 0)
            def basis(d, k): k = (k-d*k.dot(d)).normalized(); return Matrix((d, k, d.cross(k))).transposed()
            d0 = (s.head[F]-s.head[U]).normalized(); d1 = (E-o).normalized()
            hinge = d1.cross(pl).normalized()
            qu = basis(d1, hinge.cross(d1))@basis(d0, back).transposed()
            place(U, qu, o)
            f0 = (s.head[N]-s.head[F]).normalized(); f1 = (T-E).normalized()
            tw = g(K+'t', 0)           # palm twist about the forearm (+ = thumb up / supinate)
            qf = basis(f1, hinge.cross(f1))@basis(f0, back).transposed()
            place(F, Matrix.Rotation(math.radians(sd*tw*.5), 3, f1)@qf, E)
            wr = g(K+'h', (0, 0))      # wrist: bend towards the palm, bend towards the thumb
            q = Matrix.Rotation(math.radians(sd*tw), 3, f1)@qf
            hd_, dd, ff, nn, _ = s.hands[sd]
            fw, nw = q@ff, q@nn; dw = q@dd
            q = Matrix.Rotation(math.radians(wr[0]), 3, dw.cross(nw))@Matrix.Rotation(math.radians(wr[1]), 3, dw.cross(fw))@q
            place(N, q, T)
            # legs
            ft = g(K+'f', (0, 0, 0)); U, F, N = S+'UpLeg', S+'Leg', S+'Foot'
            o = P['Hips']+Q['Hips']@(s.head[U]-s.head['Hips'])
            tilt = g(K+'ft', 0)        # heel lift, degrees; the ball of the foot stays down
            ball = s.head[S+'ToeBase']; qf = Matrix.Rotation(math.radians(tilt), 3, 'X')
            T = ball+qf@(s.head[N]-ball)+V(sd*ft[0], -ft[1], ft[2])*H
            a = (s.head[F]-s.head[U]).length; b = (s.head[N]-s.head[F]).length
            v = T-o; L = min(v.length, (a+b)*.9995); v.normalize()
            kn = Q['Hips']@V(sd*.12, -1, 0); kn = (kn-v*kn.dot(v)).normalized()
            x = (a*a-b*b+L*L)/(2*L); y = math.sqrt(max(a*a-x*x, 0)); E = o+v*x+kn*y; T = o+v*L
            fr = V(0, -1, 0)
            d0 = (s.head[F]-s.head[U]).normalized(); place(U, basis((E-o).normalized(), kn)@basis(d0, fr).transposed(), o)
            f0 = (s.head[N]-s.head[F]).normalized(); place(F, basis((T-E).normalized(), kn)@basis(f0, fr).transposed(), E)
            place(N, qf, T); place(S+'ToeBase', I)
        for n, k in (('head_end', 'A'), ('headfront', 'B')):   # spare bones: free props
            if g(k) is None: place(n, Q['Head'])
            else:
                p = g(k)
                follow = {1: 'LeftHand', 2: 'RightHand', 3: 'Spine', 4: 'Hips'}.get(int(round(g(k+'on', 0))) % 10)
                q = rot(g(k+'r', (0, 0, 0)))
                pos = V(p[0], -p[1], p[2])*H
                on = g(k+'on', 0)
                if follow and on < 9: q = Q[follow]@q; pos = P[follow]+Q[follow]@pos
                elif follow: h = s.hands[1 if follow == 'LeftHand' else -1]; pos = P[follow]+Q[follow]@(h[1]*h[4]*.5+h[3]*.012*H)+pos
                place(n, q, pos, max(g(k+'s', 1), .001))
        out = {}
        for b in s.order:
            p = s.par[b]
            L = s.rest[b].inverted()@G[b] if p is None else (s.rest[p].inverted()@s.rest[b]).inverted()@(G[p].inverted()@G[b])
            out[b] = L
        s.last = (P, Q)
        return out

    def point(s, bone, p, c):
        """World place of rest-space point p on a bone under controls c."""
        s.hands = {1: s.hand(1), -1: s.hand(-1)} if not hasattr(s, 'hands') else s.hands
        s.solve(c); P, Q = s.last; return P[bone]+Q[bone]@(p-s.head[bone])
    def aim(s, K, bone, p, target, c, n=14):
        """Arm target that brings point p of the hand or its tool onto a world target."""
        c = dict(c); S_ = 'Left' if K == 'L' else 'Right'; sd = 1 if K == 'L' else -1
        A = (s.head[S_+'ForeArm']-s.head[S_+'Arm']).length+(s.head[S_+'Hand']-s.head[S_+'ForeArm']).length
        T = np.array(target); x = np.array(c[K], float); f = lambda x: np.array(s.point(bone, p, dict(c, **{K: tuple(x)}))); best = (9, x)
        for i in range(n):
            r = T-f(x); e = np.linalg.norm(r); best = min(best, (e, x), key=lambda q: q[0])
            J = np.array([(f(x+d)-f(x-d))/.04 for d in np.eye(3)*.02]).T
            x = x+np.linalg.solve(J.T@J+np.eye(3)*2e-4, J.T@r).clip(-.25, .25); m = np.linalg.norm(x); x = x/max(m, 1)
        c[K] = tuple(float(v) for v in best[1])
        print('## aim', s.name, K, 'miss %.3f m' % (Vector(target)-s.point(bone, p, c)).length, 'at', [round(q, 2) for q in s.point(bone, p, c)], tuple(round(a, 2) for a in c[K])); return c[K]
    def aim2(s, K, bone, pts, targets, c, n=60, wide=(75, 55, 45), w=(1, .6)):
        """Like aim, but also turns the wrist: brings two points of a tool onto two world targets. Returns (arm, twist, wrist)."""
        c = dict(c); W = np.array([1, 1, 1, .01, .01, .01]); t0 = np.array([*c[K], c.get(K+'t', 0), *c.get(K+'h', (0, 0))], float)*W
        put = lambda x: dict(c, **{K: tuple(x[:3]), K+'t': x[3]*100, K+'h': (x[4]*100, x[5]*100)}); T = [np.array(t) for t in targets]
        res = lambda x: np.concatenate([(np.array(s.point(bone, p, put(x)))-t)*k for p, t, k in zip(pts, T, w)]+[(x[3:]-t0[3:])*.004]); best = (9, t0); lim = np.array(wide)/100
        for sd_ in (0, .5, -.5, .9, -.9):
            x = t0.copy(); x[3] = np.clip(x[3]+sd_, -lim[0], lim[0])
            for i in range(n//2):
                r = res(x); e = np.linalg.norm(r)
                if e < best[0]: best = (e, x.copy())
                J = np.array([(res(x+d)-res(x-d))/.02 for d in np.eye(6)*.01]).T
                x = x+np.linalg.solve(J.T@J+np.eye(6)*1e-4, -J.T@r).clip(-.2, .2); m = np.linalg.norm(x[:3])
                if m > .99: x[:3] *= .99/m
                x[3:] = np.clip(x[3:], -lim, lim)
        x = best[1]; got = [s.point(bone, p, put(x)) for p in pts]
        print('## aim2', s.name, K, 'miss', [round((g-Vector(t)).length, 3) for g, t in zip(got, targets)], 'arm', tuple(round(float(a), 2) for a in x[:3]), 'twist', round(float(x[3]*100)), 'wrist', [round(float(a*100)) for a in x[4:]])
        return tuple(float(a) for a in x[:3]), float(x[3]*100), (float(x[4]*100), float(x[5]*100))
    def drop(s, spots, near=.03, most=20):
        """Delete loose mesh scraps (up to `most` faces) whose middle lies near one of the given rest places."""
        import bmesh
        bm = bmesh.new(); bm.from_mesh(s.mesh.data); key = {}
        for v in bm.verts: key.setdefault(tuple(round(a, 4) for a in v.co), []).append(v)
        todo = set(bm.verts); dead = []
        while todo:
            st = [todo.pop()]; isl = [st[0]]
            while st:
                v = st.pop()
                for o in [e.other_vert(v) for e in v.link_edges]+key[tuple(round(a, 4) for a in v.co)]:
                    if o in todo: todo.remove(o); st.append(o); isl.append(o)
            f = {f for v in isl for f in v.link_faces}; m = sum((v.co for v in isl), Vector())/len(isl)
            if len(f) <= most and any((m-Vector(p)).length < near for p in spots): dead += isl
        print('## dropped', s.name, len(dead), 'verts'); bmesh.ops.delete(bm, geom=dead, context='VERTS'); bm.to_mesh(s.mesh.data); bm.free()
    def palm(s, sd):
        o, d, f, n, L = s.hand(sd); return o+d*L*.5+n*.02*s.H

    def clip(s, name, dur, tracks, loop=True, extra=None):
        s.hands = {1: s.hand(1), -1: s.hand(-1)} if not hasattr(s, 'hands') else s.hands
        n = round(dur*FPS); act = bpy.data.actions.new(name); s.arm.animation_data_create(); s.arm.animation_data.action = act
        cur = {k: Curve(v, dur, loop) for k, v in tracks.items()}
        prev = {}; spots = {}; was = {}; worst = {}
        for f in range(n+1):
            t = f/FPS; c = {k: u(t) for k, u in cur.items()}
            if extra: extra(t, c)
            got = s.solve(c)
            for b in ('head_end', 'headfront', 'LeftHand', 'RightHand'):
                q = s.last[0][b].copy()
                if b in was: worst[b] = max(worst.get(b, (0, 0)), (round((q-was[b]).length, 3), round(t, 2)))
                was[b] = q
            for b, m in got.items():
                pb = s.arm.pose.bones[b]; l, q, sc = m.decompose()
                if b in prev and prev[b].dot(q) < 0: q.negate()
                if b in prev and b in ('LeftArm', 'RightArm', 'LeftForeArm', 'RightForeArm', 'Head'): worst[b+' turn'] = max(worst.get(b+' turn', (0, 0)), (round(math.degrees(2*math.acos(min(1, abs(prev[b].dot(q)))))), round(t, 2)))
                prev[b] = q.copy(); pb.rotation_mode = 'QUATERNION'; pb.location = l; pb.rotation_quaternion = q; pb.scale = sc
                pb.keyframe_insert('rotation_quaternion', frame=f)
                if b in ('Hips', 'head_end', 'headfront'): pb.keyframe_insert('location', frame=f); pb.keyframe_insert('scale', frame=f)
        act.use_fake_user = True
        bad = {b: v for b, v in worst.items() if v[0] > (22 if 'turn' in b else .10)}
        print('## jumps', s.name, name, bad or 'none')
        tr = s.arm.animation_data.nla_tracks.new(); tr.name = name; tr.strips.new(name, 0, act); tr.mute = True
        s.arm.animation_data.action = None
        s.clips = getattr(s, 'clips', []) + [(name, dur, loop)]

    def export(s, path):
        for o in bpy.data.objects: o.select_set(True)
        bpy.context.scene.frame_set(0)
        for p in s.arm.pose.bones: p.matrix_basis.identity()
        for t in s.arm.animation_data.nla_tracks: t.mute = False
        bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_animation_mode='NLA_TRACKS', export_force_sampling=True,
            export_optimize_animation_size=True, export_image_format='NONE', export_yup=True, export_skins=True, export_def_bones=False, export_rest_position_armature=True)

class Curve:
    """Smooth keys without overshoot. Values: number or tuple. (t, value[, 'l' = linear in])"""
    def __init__(s, keys, dur, loop):
        if not isinstance(keys, list): keys = [(0, keys)]
        s.sc = not isinstance(keys[0][1], (tuple, list)); s.dur = dur; s.loop = loop
        s.t = np.array([k[0] for k in keys], float); s.v = np.array([[k[1]] if s.sc else list(k[1]) for k in keys], float)
        if loop and len(keys) > 1 and s.t[-1] < dur-1e-6: s.t = np.append(s.t, dur+s.t[0]); s.v = np.vstack([s.v, s.v[:1]])
        n = len(s.t); s.m = np.zeros_like(s.v)
        if n > 2:
            h = np.diff(s.t)[:, None]; d = np.diff(s.v, axis=0)/h
            def tan(d0, d1, h0, h1): return np.where(d0*d1 > 0, 3*(h0+h1)/((2*h1+h0)/np.where(d0 == 0, 1, d0)+(h1+2*h0)/np.where(d1 == 0, 1, d1)), 0)
            for i in range(1, n-1): s.m[i] = tan(d[i-1], d[i], h[i-1], h[i])
            if loop: s.m[0] = s.m[-1] = tan(d[-1], d[0], h[-1], h[0])
    def __call__(s, t):
        if len(s.t) == 1: r = s.v[0]
        else:
            if s.loop and t < s.t[0]: t += s.dur
            t = min(max(t, s.t[0]), s.t[-1]); i = min(np.searchsorted(s.t, t, 'right')-1, len(s.t)-2)
            h = s.t[i+1]-s.t[i]; u = (t-s.t[i])/h; a, b = s.v[i], s.v[i+1]
            r = a*(1+2*u)*(1-u)**2+s.m[i]*h*u*(1-u)**2+b*u*u*(3-2*u)+s.m[i+1]*h*u*u*(u-1)
        return float(r[0]) if s.sc else tuple(float(x) for x in r)

# ---------------------------------------------------------------- prop geometry
def material(name, png):
    mat = bpy.data.materials.new(name); mat.use_nodes = True
    bs = next(n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'); t = mat.node_tree.nodes.new('ShaderNodeTexImage')
    t.image = bpy.data.images.load(png); mat.node_tree.links.new(t.outputs[0], bs.inputs['Base Color']); bs.inputs['Roughness'].default_value = 1
    return mat

class Geo:
    def __init__(s): s.v = []; s.f = []
    def _add(s, vs, fs, sw):   # fs: (indices, uvs in 0..1 inside the swatch)
        n = len(s.v); s.v += [Vector(p) for p in vs]; s.f += [([i+n for i in a], uv, sw) for a, uv in fs]; return s
    def box(s, c, d, sw, xf=None, taper=1, skip=''):
        x, y, z = [a/2 for a in d]; t = taper
        vs = [(-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z), (-x*t, -y*t, z), (x*t, -y*t, z), (x*t, y*t, z), (-x*t, y*t, z)]
        m = (xf or Matrix()); vs = [Vector(c)+(m@Vector(p)) for p in vs]
        q = [(0, 1), (1, 1), (1, 0), (0, 0)]; F = dict(b=(3, 2, 1, 0), t=(4, 5, 6, 7), f=(0, 1, 5, 4), r=(1, 2, 6, 5), k=(2, 3, 7, 6), l=(3, 0, 4, 7))
        top = [(0, .22), (1, .22), (1, 0), (0, 0)]
        return s._add(vs, [(i, top if k == 't' else q) for k, i in F.items() if k not in skip], sw)
    def lathe(s, prof, n, sw, c=(0, 0, 0), axis=None, cap=True, squash=1, phase=0):
        """prof: [(radius, z)] bottom to top; axis: Matrix turning Z to the wanted axis"""
        m = axis or Matrix(); vs = []; fs = []; k = len(prof)
        z0, z1 = prof[0][1], prof[-1][1]
        for r, z in prof:
            for i in range(n):
                a = math.tau*(i+phase)/n; vs.append(Vector(c)+m@Vector((r*math.cos(a), r*math.sin(a)*squash, z)))
        for j in range(k-1):
            va, vb = 1-j/(k-1), 1-(j+1)/(k-1); lo, hi = prof[j][0] < 1e-5, prof[j+1][0] < 1e-5
            sj = sw[j] if isinstance(sw, (list, tuple)) else sw
            for i in range(n):
                i2 = (i+1) % n; a, b, c_, d = j*n+i, j*n+i2, (j+1)*n+i2, (j+1)*n+i; u, w = i/n, (i+1)/n
                if lo: f = ([a, c_, d], [(u, va), (w, vb), (u, vb)])
                elif hi: f = ([a, b, d], [(u, va), (w, va), (u, vb)])
                else: f = ([a, b, c_, d], [(u, va), (w, va), (w, vb), (u, vb)])
                fs.append((f, sj))
        if cap:
            for j, rev, vv in ((0, True, .9), (k-1, False, .05)):
                if prof[j][0] > 1e-5:
                    ids = [j*n+i for i in range(n)]; ids = ids[::-1] if rev else ids
                    fs.append(((ids, [(.5+.4*math.cos(math.tau*i/n), vv) for i in range(n)]), sw[0 if rev else -1] if isinstance(sw, (list, tuple)) else sw))
        n0 = len(s.v); s.v += [Vector(p) for p in vs]; s.f += [([i+n0 for i in f[0]], f[1], q) for f, q in fs]; return s
    def tube(s, pts, r, n, sw, caps=True):
        pts = [Vector(p) for p in pts]; vs = []; fs = []
        for i, p in enumerate(pts):
            d = (pts[min(i+1, len(pts)-1)]-pts[max(i-1, 0)]).normalized(); a = d.orthogonal().normalized() if i == 0 else (a-d*a.dot(d)).normalized(); b = d.cross(a)
            rr = r[i] if isinstance(r, (list, tuple)) else r
            vs += [p+(a*math.cos(math.tau*k/n)+b*math.sin(math.tau*k/n))*rr for k in range(n)]
        for i in range(len(pts)-1):
            for k in range(n):
                k2 = (k+1) % n; fs.append(([i*n+k, i*n+k2, (i+1)*n+k2, (i+1)*n+k], [(k/n, .7), ((k+1)/n, .7), ((k+1)/n, .2), (k/n, .2)]))
        if caps: fs += [(list(range(n))[::-1], [(.5, .8)]*n), ([(len(pts)-1)*n+k for k in range(n)], [(.5, .1)]*n)]
        return s._add(vs, fs, sw)
    def sheet(s, rows, sw, both=True, tile=False):
        """rows of points -> cloth strip"""
        m = len(rows[0]); vs = [p for r in rows for p in r]; fs = []; k = len(rows)
        for i in range(k-1):
            sj = sw[i] if isinstance(sw, (list, tuple)) else sw
            for j in range(m-1):
                ids = [i*m+j, i*m+j+1, (i+1)*m+j+1, (i+1)*m+j]; uv = [(j/(m-1), i/(k-1)), ((j+1)/(m-1), i/(k-1)), ((j+1)/(m-1), (i+1)/(k-1)), (j/(m-1), (i+1)/(k-1))]
                if tile: uv = [(0, 0), (1, 0), (1, 1), (0, 1)]
                fs.append((ids, uv, sj))
                if both: fs.append((ids[::-1], uv[::-1], sj))
        n0 = len(s.v); s.v += [Vector(p) for p in vs]; s.f += [([a+n0 for a in i], uv, q) for i, uv, q in fs]; return s
    def tris(s): return sum(len(f[0])-2 for f in s.f)
    def mesh(s, sws, xf=None, sheet=False):
        k0 = 1 if sheet else STRIP
        me = bpy.data.meshes.new('g'); m = xf or Matrix()
        me.from_pydata([m@p for p in s.v], [], [f[0] for f in s.f]); uv = me.uv_layers.new(name='UVMap'); i = 0
        flip = m.to_3x3().determinant() < 0
        for p, (ids, uvs, sw) in zip(me.polygons, s.f):
            for a, b in uvs: uv.data[i].uv = ((sws[sw]+.1+.8*a)/SW, k0*(.94-.88*b)); i += 1
        if flip: me.flip_normals()
        me.validate(); return me

def frame(o, x, y, z): return Matrix.Translation(o)@Matrix((x, y, z)).transposed().to_4x4()

def grip(c, side, tilt=35, along=.5, off=.02):
    """Frame of a held tool: z runs out of the fist on the thumb side, tilted towards the fingers; y is out of the palm."""
    o, d, f, n, L = c.hand(side); t = math.radians(tilt); z = (f*math.cos(t)+d*math.sin(t)).normalized(); y = n; x = y.cross(z)
    return frame(o+d*L*along+n*off*c.H, x, y, z)

def sheet(c, out, sets=(), cols=7, yaw=32, only=None, px=270):
    """Contact sheet: one row per clip, evenly spaced frames, plus the set piece."""
    sc = bpy.context.scene; W = 1.5; made = []
    tr = {t.name: t for t in s_tracks(c)}
    clips = [k for k in c.clips if not only or k[0] in only]
    src = [bpy.data.objects.new('set', g) for g in sets]
    for t in tr.values(): t.mute = True
    c.far.hide_render = True
    for r, (n, dur, loop) in enumerate(clips):
        act = bpy.data.actions[n]; c.arm.animation_data.action = act
        if act.slots: c.arm.animation_data.action_slot = act.slots[0]
        for k in range(cols):
            sc.frame_set(round(dur*FPS*k/(cols if loop else cols-1))); dg = bpy.context.evaluated_depsgraph_get()
            me = bpy.data.meshes.new_from_object(c.mesh.evaluated_get(dg), depsgraph=dg)
            for g in [me]+list(sets):
                o = bpy.data.objects.new('x', g); sc.collection.objects.link(o)
                o.matrix_world = Matrix.Translation((k*W, 0, -r*W*1.12))@Matrix.Rotation(math.radians(8), 4, 'X')@Matrix.Rotation(math.radians(yaw), 4, 'Z'); made.append(o)
    c.arm.animation_data.action = None; c.mesh.hide_render = True
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam
    w, h = cols*W, len(clips)*W; cam.data.type = 'ORTHO'; cam.data.ortho_scale = max(w, h*1.12); cam.location = (w/2-W/2, -12, -h*1.12/2+W*1.0); cam.rotation_euler = (math.radians(90), 0, 0)
    sc.render.resolution_x = int(cols*px); sc.render.resolution_y = int(len(clips)*px*1.12)
    sc.view_settings.view_transform = 'Standard'; sc.render.engine = 'BLENDER_WORKBENCH'
    sh = sc.display.shading; sh.light = 'FLAT'; sh.color_type = 'TEXTURE'; sh.show_cavity = True; sc.display.render_aa = '8'
    wd = bpy.data.worlds.new('w'); sc.world = wd; wd.color = (.35, .3, .3); sc.render.filepath = out; bpy.ops.render.render(write_still=True)
    for o in made+[cam]: bpy.data.objects.remove(o)
    c.mesh.hide_render = False
def s_tracks(c): return list(c.arm.animation_data.nla_tracks)
