"""Set pieces beside each NPC, in the NPC's own space (faces -Y, +X = its left, metres). One shared palette texture."""
from rigkit import *
def rx(a): return Matrix.Rotation(math.radians(a), 4, 'X')
def ry(a): return Matrix.Rotation(math.radians(a), 4, 'Y')
def rz(a): return Matrix.Rotation(math.radians(a), 4, 'Z')

def forge():
    g = Geo(); y = -.455
    g.lathe([(.19, 0), (.165, .12), (.175, .24)], 8, 'wood', (0, y, 0), phase=.5)
    g.lathe([(.183, .15), (.183, .19)], 8, 'iron', (0, y, 0), cap=False, phase=.5)
    g.box((0, y, .275), (.24, .15, .07), 'iron', taper=.7); g.box((0, y, .335), (.13, .10, .06), 'iron')
    g.box((.02, y, .40), (.30, .15, .08), 'steel')
    g.lathe([(.062, 0), (.045, .09), (0, .19)], 6, 'steel', (-.12, y, .405), axis=ry(-90))
    b = (-.66, -.30, 0)                                      # brazier
    for a in (30, 150, 270):
        p = V(math.cos(math.radians(a)), math.sin(math.radians(a)), 0); g.tube([V(*b)+p*.20, V(*b)+p*.13+V(0, 0, .26)], .016, 3, 'iron', caps=False)
    g.lathe([(.10, .22), (.20, .30), (.215, .40)], 8, 'iron', b)
    g.lathe([(.195, .385), (.12, .45), (0, .47)], 7, 'hot', b, cap=False)
    r = (.72, .08, 0)                                        # rack: posts, rail, blades waiting for work
    for sx in (-.27, .27): g.box((r[0]+sx, r[1], .41), (.055, .055, .82), 'wood', taper=.85)
    g.box((r[0], r[1], .74), (.70, .045, .055), 'dark'); g.box((r[0], r[1], .22), (.58, .04, .045), 'dark')
    for i, (x, h, k) in enumerate(((-.15, .50, 'red'), (.0, .56, 'indigo'), (.15, .44, 'dark'))):
        g.box((r[0]+x, r[1]-.055, .70-h*.5), (.036, .014, h), 'steel', taper=.9); g.box((r[0]+x, r[1]-.055, .72), (.09, .03, .02), 'amber'); g.box((r[0]+x, r[1]-.055, .80), (.032, .028, .15), k)
    q = (.60, -.44, 0)                                       # the ferry ledger, open on a crate
    g.box((q[0], q[1], .16), (.32, .28, .32), 'wood'); g.box((q[0], q[1], .325), (.35, .31, .025), 'dark')
    for sx in (-1, 1): g.box((q[0]+sx*.066, q[1], .352), (.13, .19, .018), 'cream', xf=ry(-sx*7))
    g.box((q[0], q[1], .342), (.29, .21, .012), 'indigo'); g.box((q[0]+.02, q[1]-.05, .372), (.10, .012, .012), 'dark', xf=rz(25))
    return g

def bottle(g, c, sw, s=1.0, liquid=None):
    g.lathe([(.034*s, 0), (.046*s, .035*s), (.040*s, .075*s), (.015*s, .10*s), (.018*s, .135*s)], 6, [sw, sw, sw, 'pale'], c)

def stall():
    g = Geo(); y = -.53
    g.box((0, y, .475), (1.42, .46, .05), 'pale'); g.box((0, y+.02, .23), (1.28, .36, .44), 'wood', skip='tb')
    g.sheet([[V(x, y-.236, z) for x in (-.70, -.35, 0, .35, .70)] for z in (.49, .20)], 'red')      # drape with a scalloped hem
    g.sheet([[V(x, y-.242, z) for x in (-.70, .70)] for z in (.485, .43)], 'cream')
    for sx in (-.68, .68):
        g.box((sx, y-.20, .90), (.05, .05, 1.80), 'wood'); g.box((sx, .22, .98), (.05, .05, 1.96), 'wood')
    ys = ((-.86, 1.69), (-.79, 1.79), (-.32, 1.92), (.30, 2.02))
    g.sheet([[V(x, a, z) for x in (-.80, -.27, .27, .80)] for a, z in ys[1:]], 'stripe')
    g.sheet([[V(x, a, z) for x in (-.80, -.27, .27, .80)] for a, z in ys[:2]], 'red')
    g.box((-.87, y-.20, 1.22), (.28, .03, .36), 'sign'); g.box((-.86, y-.20, 1.42), (.34, .035, .035), 'dark')                                              # gourd sign
    g.lathe([(.05, -.02), (.10, .04), (.10, .16), (.05, .22)], 7, ['dark', 'hot', 'dark'], (.93, y-.20, 1.16)); g.box((.82, y-.20, 1.42), (.30, .035, .035), 'dark')
    z = .50
    for i, (x, k, s) in enumerate(((-.60, 'red', 1.25), (-.49, 'red', 1.25), (-.38, 'leaf', 1.25), (-.54, 'amber', 1.1))): bottle(g, (x, y-.06+(.13 if i == 3 else 0), z), k, s)
    g.box((-.05, y-.09, z+.012), (.32, .20, .024), 'dark')                                            # rice balls on a tray
    for x, dy in ((-.13, 0), (.0, .02), (.07, -.04)): g.lathe([(.055, 0), (.045, .045), (0, .085)], 3, 'cream', (x-.02, y-.09+dy, z+.024), phase=.25, cap=False); g.box((x-.02, y-.128+dy, z+.045), (.036, .012, .045), 'indigo', skip='kb')
    g.lathe([(.11, 0), (.15, .10)], 8, 'straw', (.38, y-.06, z)); 
    for a, k in ((0, 'amber'), (2.1, 'red'), (4.2, 'amber')): g.lathe([(.035, 0), (.055, .04), (0, .085)], 5, k, (.38+.06*math.cos(a), y-.06+.06*math.sin(a), z+.07), cap=False)
    g.lathe([(.12, 0), (.14, .15), (.13, .30)], 7, 'dark', (.98, -.30, 0)); g.lathe([(.142, .10), (.142, .16)], 7, 'straw', (.98, -.30, 0), cap=False)
    return g

def net_frame():
    g = Geo(); y = .42
    for sx in (-.62, .62): g.tube([(sx*1.05, y, 0), (sx, y, 1.28)], [.036, .028], 5, 'wood')
    g.tube([(-.76, y, 1.20), (.76, y, 1.20)], .024, 5, 'pale')
    g.sheet([[V(x, y-.02-.10*z0-.03*math.cos(x*9), 1.20-z0*(1-.16*math.cos(x*4.6))) for x in np.linspace(-.58, .58, 6)] for z0 in (0, .28, .56, .84)], 'net', both=False, tile=True)
    for i, x in enumerate((-.58, -.35, -.12, .12, .35, .58)): g.lathe([(0, -.045), (.045, 0), (0, .045)], 5, 'amber' if i % 2 else 'red', (x, y-.104-.03*math.cos(x*9), 1.18-.84*(1-.16*math.cos(x*4.6))), cap=False)
    g.lathe([(.17, 0), (.21, .20)], 8, 'straw', (-.62, .02, 0)); g.lathe([(.19, .17), (.10, .27), (0, .29)], 7, 'net', (-.62, .02, 0), cap=False)
    return g

def skiff():
    """Half-built skiff keel-down on two trestles, bow to his right."""
    g = Geo(); y = -.54; xs = (-.58, -.28, .13, .56, .90); w = (.0, .13, .20, .19, .13); zb = (.48, .30, .25, .25, .29); zt = (.62, .51, .46, .46, .50)
    for sd in (-1, 1):
        rows = [[V(x, y+sd*k*b, z0+(z1-z0)*a) for x, b, z0, z1 in zip(xs, w, zb, zt)] for a, k in ((1, 1), (.5, .82), (0, .12))]
        g.sheet(rows, ['wood', 'pale']); g.tube([p+V(0, 0, .008) for p in rows[0]], .02, 3, 'dark')
    g.box((.90, y, .38), (.03, .25, .22), 'dark')
    for x, b in ((-.07, .15), (.34, .19)): g.box((x, y, .44), (.05, b*2, .035), 'pale')
    for x in (-.12, .66):
        g.box((x, y, .225), (.07, .52, .06), 'wood')
        for sd in (-1, 1): g.box((x, y+sd*.20, .10), (.055, .055, .22), 'dark', xf=rx(sd*12))
    for i in range(3): g.box((-.80+.05*(i % 2), .25, .045+i*.055), (.26-.05*i, .95-.12*i, .05), 'pale' if i % 2 else 'wood', xf=rz(7*i-5))
    return g

def washing():
    g = Geo(); y = .40; h = 1.06
    for sx in (-.78, .78):
        g.tube([(sx, y, 0), (sx, y, h+.10)], [.034, .026], 5, 'wood'); g.box((sx, y, h+.03), (.05, .20, .035), 'dark')
    ln = lambda x: h-.05*(1-(x/.78)**2)
    g.tube([(x, y, ln(x)) for x in (-.78, -.3, .3, .78)], .009, 3, 'straw', caps=False)
    for x0, x1, l, k in ((-.70, -.44, .40, 'cream'), (-.38, -.02, .52, 'red'), (.06, .34, .44, 'cream'), (.42, .70, .58, 'indigo')):
        g.sheet([[V(x, y-.012+(.03*math.sin(x*16) if t else 0), ln(x)-t*l) for x in np.linspace(x0, x1, 4)] for t in (0, .55, 1)], k, both=False)
        for x in (x0+.03, x1-.03): g.box((x, y-.015, ln(x)), (.022, .035, .05), 'pale')
    return g

def lookout():
    g = Geo(); p = (.55, .10, 0)
    g.lathe([(.12, 0), (.10, .08), (.095, .44), (.125, .47), (.10, .53)], 7, ['dark', 'wood', 'dark', 'dark'], p)
    g.lathe([(.13, .16), (.145, .20), (.13, .24), (.145, .28), (.125, .32)], 7, 'straw', p, cap=False)
    q = (-.62, .12, 0); g.tube([q, (-.60, .12, 1.75)], [.035, .024], 5, 'wood')                        # storm pennant
    g.sheet([[V(-.60-.05*i, .12+.03*math.sin(i*1.6), z) for i in range(0, 11, 5)] for z in (1.70, 1.42)], 'red')
    g.tube([(-.60, .12, 1.30), (-.60, -.10, 1.30)], .016, 4, 'iron')
    g.lathe([(.03, 0), (.075, .02), (.065, .10), (0, .15)], 6, 'amber', (-.60, -.09, 1.13))
    return g

def choice():
    """Two standing lanterns: jade for the Easy tide, red for the Hard tide."""
    g = Geo()
    for sx, k, h in ((.62, 'leaf', .0), (-.62, 'red', .16)):
        y = -.02; g.lathe([(.15, 0), (.12, .10)], 6, 'stone', (sx, y, 0)); g.box((sx, y, .30+h/2), (.06, .06, .42+h), 'dark')
        z = .50+h; g.box((sx, y, z), (.24, .24, .03), 'dark'); g.box((sx, y, z+.13), (.17, .17, .23), k, skip='tb', taper=1.12)
        g.lathe([(.23, 0), (.05, .12), (0, .17)], 4, 'dark', (sx, y, z+.25), phase=.5); 
        for i in range(1 if sx > 0 else 3): g.box((sx-(0 if sx > 0 else .06)+i*.06 if sx < 0 else sx, y-.105, z+.13), (.03, .02, .10), 'amber', skip='k')
    return g

SETS_OF = dict(haru=forge, daikichi=stall, sachi=net_frame, ren=skiff, yuzu=washing, issei=lookout, shiori=choice)
