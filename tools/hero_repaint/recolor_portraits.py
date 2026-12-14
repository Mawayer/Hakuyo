# Recolours the tunic in the two knight portraits to match the repainted hero: ivory cloth, an
# indigo collar trim where it meets the scarf, the painted line art kept.
#   python recolor_portraits.py <original_dir> <out_dir>
# <original_dir> holds portrait_knight_calm.png and portrait_knight_guarded.png from before the
# repaint (git show b455a87:assets/portraits/portrait_knight_calm.png > ...). Needs numpy, Pillow.
import sys
import numpy as np
from PIL import Image, ImageFilter
def hexc(h): return np.array([int(h[i:i+2],16) for i in (1,3,5)],np.float32)/255
s2l=lambda c: np.where(c<=0.04045,c/12.92,((c+0.055)/1.055)**2.4)
l2s=lambda c: np.where(np.clip(c,0,1)<=0.0031308,np.clip(c,0,1)*12.92,1.055*np.clip(c,0,1)**(1/2.4)-0.055)
IVORY,INDIGO=hexc("#DDD4C4"),hexc("#2E3D59")
def dil(m,k): return np.asarray(Image.fromarray((m*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(k)))>127
def blur(m,k): return np.asarray(Image.fromarray((m*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(k))).astype(np.float32)/255
for n in ("calm","guarded"):
    a=np.asarray(Image.open(f"{sys.argv[1]}/portrait_knight_{n}.png").convert("RGB")).astype(np.float32)/255
    mx=a.max(-1); mn=a.min(-1); sat=(mx-mn)/np.maximum(mx,1e-4); r,g,b=a[...,0],a[...,1],a[...,2]
    H=a.shape[0]; yy=np.repeat(np.arange(H)[:,None],H,1)
    bg=(b>r+0.06)&(b>g+0.03)
    red=(r>g*1.4)&(r>b*1.3)&(sat>0.35)
    tunic=~bg&~red&(mx<0.45)&(yy>640)
    L=s2l(a)@np.array([0.2126,0.7152,0.0722])
    ref=np.median(L[tunic]); ratio=np.clip(L/ref,0.25,1.6)
    ratio=np.where(ratio>1,1+(ratio-1)*0.5,ratio)
    ivory=l2s(s2l(IVORY)[None,None]*ratio[...,None]); indigo=l2s(s2l(INDIGO)[None,None]*np.clip(ratio,0.5,1.3)[...,None])
    # indigo collar trim: the tunic's neckline, where it meets the scarf
    trim=tunic&dil(red,31)&~dil(bg,9)
    out=a.copy()
    out=np.where(tunic[...,None],ivory,out)
    tw=np.clip(blur(trim,1.2),0,1)[...,None]*tunic[...,None]
    out=out*(1-tw)+indigo*tw
    # soften the mask edge against the outline (anti-alias by 1px blend)
    # keep the painted line art (the outline strokes are much darker than the cloth)
    lr=L/ref; line=np.clip((0.62-lr)/0.2,0,1)*tunic
    line=np.maximum(line, tunic&dil(bg,5)&(lr<0.85))
    lw=blur(line.astype(np.float32),0.6)[...,None]
    out=out*(1-lw)+(a*0.55+out*0.45)*lw
    edge=blur(tunic,0.7)[...,None]; out=a*(1-edge)+out*edge
    Image.fromarray((np.clip(out,0,1)*255+0.5).astype(np.uint8)).save(f"{sys.argv[2]}/portrait_knight_{n}.png", optimize=True)
