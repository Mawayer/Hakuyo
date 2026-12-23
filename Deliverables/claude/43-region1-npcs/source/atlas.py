"""Pack 43 textures: painted body (from source/meshy) + prop colour strip -> stage/npcs/tex"""
import numpy as np, sys
from PIL import Image, ImageFilter
from swatches import BODY, SETS
def palette(names):
    from PIL import Image, ImageFilter
    C = dict(wood=(150, 98, 60), pale=(214, 172, 116), dark=(84, 54, 44), iron=(74, 76, 92), steel=(142, 148, 164), hot=(255, 150, 54), glow=(255, 236, 150),
             red=(190, 44, 44), cream=(244, 228, 194), net=(74, 164, 160), netd=(42, 108, 116), straw=(222, 178, 92), indigo=(44, 62, 116), rope=(196, 156, 98),
             jade=(94, 232, 156), leaf=(74, 128, 78), amber=(255, 190, 84), paper=(255, 226, 160), leather=(120, 74, 46), stone=(128, 118, 128), plum=(112, 52, 84), blue=(70, 130, 190), white=(250, 246, 236), rice=(252, 248, 240), nori=(36, 48, 44))
    C.update(stripe=C['red'], sign=C['dark'])
    rng = np.random.default_rng(4); out = np.zeros((96, 1024, 3)); hole = np.zeros((96, 1024), bool)
    for i, n in enumerate(names):
        c = np.array(C[n], float); y = np.linspace(0, 1, 96)[:, None]; x = np.arange(64)[None, :]
        if n in ('hot', 'glow', 'amber', 'paper', 'jade'): g = 1.06-.2*np.abs(y-.5)*2+0*x
        else: g = 1.12-.34*y+0*x
        if n in ('wood', 'pale', 'dark', 'straw', 'rope', 'leather'):
            s = np.convolve(rng.normal(0, 1, 80), np.ones(5)/5, 'same')[:64]; g = g+s[None, :]*.10+.03*np.sin(y*21+x*.3)
        else:
            s = rng.normal(0, 1, (12, 8)); s = np.asarray(Image.fromarray(s.astype(np.float32)).resize((64, 96), Image.BICUBIC)); g = g+s*.022   # soft mottling, no squares
            if n in ('red', 'cream', 'white', 'indigo', 'leaf'): g = g+.012*np.sin(x*1.57)+.012*np.sin(np.arange(96)[:, None]*1.57)      # a hint of weave
        tint = c[None, None]*g[..., None]; tint[..., 2] += (y[..., None]*14)[..., 0]
        yy, xx = np.mgrid[0:96, 0:64]
        if n == 'net':                                   # see-through mesh: the holes are cut by the shader
            u, v = (xx/64-.1)/.8*4, (yy/96-.06)/.88*4; hole[:, i*64:i*64+64] = ((u+v) % 1 > .24) & ((u-v) % 1 > .24)
            tint = np.array((168, 200, 186.))*np.ones((96, 64, 1))
        if n == 'stripe': tint = np.where((xx % 32 < 16)[..., None], tint, np.array((246, 230, 198.))*g[..., None])
        if n == 'indigo': tint = np.where((np.abs(np.hypot((xx % 22)-11, (yy % 24)-20)-9) < 1.3)[..., None], np.array((206, 214, 226.)), tint)
        if n == 'sign': tint = np.where((np.hypot(xx-32, yy-60) < 17)[..., None] | (np.hypot(xx-32, yy-34) < 11)[..., None], np.array((248, 206, 120.)), tint)
        out[:, i*64:i*64+64] = tint
    im = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.6))
    im.putalpha(Image.fromarray(np.where(hole, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.5))); return im

def issei(im):
    """Patches of the straw cape's back came out background grey: paint them as straw."""
    a = np.asarray(im).astype(float); mx, mn = a.max(2), a.min(2)
    m = (mx-mn < 16) & (mx > 105) & (mx < 200); m[:1200] = False; m[1200:, 1300:] = False
    m = np.asarray(Image.fromarray((m*255).astype(np.uint8)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(15))) > 0
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]; k = .88+.13*np.sin(xx*.33+4*np.sin(yy*.012))+.07*np.sin(xx*.9+1.7)
    b = np.where((m & (mx-mn < 40))[..., None], np.array((206, 158, 84.))*k[..., None], a)
    return Image.fromarray(b.clip(0, 255).astype(np.uint8))
D = '../stage/npcs/tex/'
for n in ['haru', 'daikichi', 'sachi', 'ren', 'yuzu', 'issei', 'shiori']:
    im = Image.open(f'meshy/{n}_tex.png').convert('RGB')
    if n == 'issei': im = issei(im)
    A = Image.new('RGBA', (1024, 1024), (0, 0, 0, 255)); A.paste(im.resize((1024, 928), Image.LANCZOS), (0, 0)); A.paste(palette(BODY), (0, 928)); A.save(D+n+'.png')
palette(SETS).save(D+'sets.png')
