# the clothes and limbs as ring topology, sampled from the sculpt. metres, glTF axes (+X his left, +Y up, +Z front)
from lib import *
S=np.load('skel.npz'); NAMES=list(S['names']); BIND=S['bind']; IB=S['ib']; J={n:BIND[i][:3,3] for i,n in enumerate(NAMES)}
g=Glb('guide.glb').mesh(); GV=g['POSITION'].astype(float); GF=g['F']; LAB=np.load('glab.npz')['lab']
def faces(sel): f=GF[sel]; a=GV[f[:,0]]; return a,GV[f[:,1]]-a,GV[f[:,2]]-a
CLOTH=faces(LAB=='?'); SCARF=faces(LAB=='scarf')
def fill(R,wrap=True):
    R=R.copy()
    for r in R:
        bad=np.isnan(r)
        if bad.all(): continue
        k=np.arange(len(r)); n=len(r); ok=~bad
        r[bad]=np.interp(k[bad],np.r_[k[ok]-n,k[ok],k[ok]+n],np.tile(r[ok],3))
    for c in R.T:
        bad=np.isnan(c)
        if bad.any() and (~bad).any(): c[bad]=np.interp(np.flatnonzero(bad),np.flatnonzero(~bad),c[~bad])
    return R
def smooth(R,ring=1,row=0):
    for _ in range(ring): R=.25*np.roll(R,1,1)+.5*R+.25*np.roll(R,-1,1)
    for _ in range(row): R[1:-1]=.25*R[:-2]+.5*R[1:-1]+.25*R[2:]
    return R
class Mesh:
    def __init__(s): s.V=[];s.UV=[];s.P=[];s.F=[];s.part=[];s.n=0
    def grid(s,P,uv,part,close=True,flip=False,skip=None,keep=None):
        """P rows x K x 3 -> quads; uv rows x (K+1) x 2 in pixels. close: the last column repeats the first (a UV seam)."""
        R,K=P.shape[:2]
        if close: P=np.concatenate([P,P[:,:1]],1); K+=1
        i=np.arange(R*K).reshape(R,K)+s.n; s.V+=list(P.reshape(-1,3)); s.UV+=list(uv.reshape(-1,2)); s.part+=[part]*(R*K); s.n+=R*K
        for r in range(R-1):
            for k in range(K-1):
                if skip and skip(r,k): continue
                a,b,c,d=i[r,k],i[r,k+1],i[r+1,k+1],i[r+1,k]
                # split along the shorter diagonal
                va,vb,vc,vd=(s.V[q] for q in (a,b,c,d))
                t=[(a,d,c),(a,c,b)] if np.linalg.norm(va-vc)<=np.linalg.norm(vb-vd) else [(a,d,b),(b,d,c)]
                for q in t: s.F.append(q[::-1] if flip else q)
        return i
    def fan(s,ring,c,uvc,part,flip=False):
        s.V.append(np.array(c));s.UV.append(np.array(uvc));s.part.append(part);m=s.n;s.n+=1
        for a,b in zip(ring[:-1],ring[1:]): s.F.append((a,m,b) if not flip else (a,b,m))
M=Mesh()
def uvrect(x0,y0,x1,y1,rows,cols): 
    r=np.asarray(rows,float); c=np.asarray(cols,float); r=(r-r[0])/(r[-1]-r[0]); c=(c-c[0])/(c[-1]-c[0])
    return np.stack(np.meshgrid(x0+c*(x1-x0),y0+r*(y1-y0)),-1)
def arclen(P): d=np.linalg.norm(np.diff(P,axis=0),axis=2).mean(1); return np.r_[0,np.cumsum(d)]
def arcw(P): Q=np.concatenate([P,P[:,:1]],1); d=np.linalg.norm(np.diff(Q,axis=1),axis=2).mean(0); return np.r_[0,np.cumsum(d)]

# ---- haori -------------------------------------------------------------------------------------------
# columns: 0 = the middle of the back, counter to his right side first (angle measured from the front, + = his left)
h=27.; side=np.linspace(-h,h,5)
ang=np.r_[np.linspace(-180,-90-h,7)[:-1],-90+side,np.linspace(-90+h,90-h,13)[1:-1],90+side,np.linspace(90+h,180,7)[1:-1]]
K=len(ang); assert K==32,K
th=np.radians(ang); D=np.stack([np.sin(th),0*th,np.cos(th)],1)
ys=np.array([.735,.700,.662,.624,.586,.548,.510,.484,.462,.432,.405,.370,.335,.3065,.291])
zc=np.interp(ys,[.29,.45,.60,.70],[.012,.012,.004,.0]); XC=.001
R=[]
for y,z in zip(ys,zc):
    O=np.tile([XC,y,z],(K,1)); t,_,_=rays(O,D,*CLOTH,.03,.185 if y<.42 else .4,y<.42); R.append(t)
R=np.array(R); R[0]=np.nan; R[1][np.abs(np.abs(ang)-90)<40]=np.nan
lim=np.minimum(.137/np.maximum(np.abs(np.sin(th)),1e-3),.118/np.maximum(np.abs(np.cos(th)),1e-3)); side_=np.abs(np.abs(ang)-90)<40
for r in range(1,7): R[r]=np.where(R[r]>lim*1.02,lim,R[r])
R[:4]=np.where((R[:4]>1.12*np.nanmin(R[4:7],0)[None])&~side_[None],np.nan,R[:4]); R=fill(R); R[1]=np.where(side_,lim*.93,R[2]*.93); R=smooth(R,1,0); R[8:10]*=.965  # the waist, under the belt
R[0]=np.interp(np.abs(np.cos(th)),[0,1],[.082,.060])
TP=np.stack([np.stack([XC+R[r]*D[:,0],np.full(K,ys[r]),zc[r]+R[r]*D[:,2]],1) for r in range(len(ys))])
# the hem dips a little at the front and the back, as on the sheet
TP[-2:,:,1]-=.006*np.cos(2*th)[None]
# two slits: the middle of the back (col 0) and his right front (beside the lapel)
SL=[(0,.013),(int(np.argmin(np.abs(ang+38))),.010)]
AH={-1:(1,6,6,10),1:(1,6,int(np.argmin(np.abs(ang-(90-h)))),int(np.argmin(np.abs(ang-(90+h)))))}
def torso():
    rows=arclen(TP); cols=arcw(TP); uv=uvrect(6,6,626,334,rows,cols)
    hole=lambda r,k: any(a<=r<b and c<=k<d for a,b,c,d in AH.values())
    # the slits are real gaps: the grid is cut there and the edges pulled apart
    n=len(ys); first=11; P=np.concatenate([TP,TP[:,:1]],1); idx=np.arange(n*(K+1)).reshape(n,K+1)+M.n
    tan=np.gradient(P,axis=1); tan/=np.linalg.norm(tan,axis=2,keepdims=True)
    dup={}
    V=P.copy(); 
    w=lambda r:(max(0,r-first)/(n-1-first))
    for r in range(first,n): V[r,0]=P[r,0]+[-SL[0][1]*w(r),0,0]; V[r,K]=P[r,0]+[SL[0][1]*w(r),0,0]
    M.V+=list(V.reshape(-1,3)); M.UV+=list(uv.reshape(-1,2)); M.part+=['torso']*(n*(K+1)); M.n+=n*(K+1)
    k1=SL[1][0]; ext={}
    for r in range(first,n):
        a=idx[r,k1]; M.V[a]=P[r,k1]-tan[r,k1]*SL[1][1]*w(r)
        if r>first: M.V.append(P[r,k1]+tan[r,k1]*SL[1][1]*w(r)); M.UV.append(uv[r,k1]); M.part.append('torso'); ext[r]=M.n; M.n+=1
    for r in range(n-1):
        for k in range(K):
            if hole(r,k): continue
            a,b,c,d=idx[r,k],idx[r,k+1],idx[r+1,k+1],idx[r+1,k]
            if k==k1: a=ext.get(r,a); d=ext.get(r+1,d)
            M.F+=[(a,d,c),(a,c,b)]
    # the lining: the same hem 9 mm further in, up under the belt, so the gap never shows a hole
    hem=[idx[-1,k] for k in range(K+1)]
    lin_rows=[n-1,n-2,n-3,n-5]; Q=[]
    for q,r in enumerate(lin_rows):
        c=np.array([XC,0,zc[r]]); p=np.array([M.V[idx[r,k]] for k in range(K+1)]); o=p-c; o[:,1]=0; L=np.linalg.norm(o,axis=1,keepdims=True); off=.007+.004*q; p=p-o/L*off; p[:,1]+=.002 if q==0 else 0; Q.append(p)
    Q=np.array(Q); luv=uvrect(6,398,626,414,[0,1,2,3],np.linspace(0,1,K+1)); li=np.arange(4*(K+1)).reshape(4,K+1)+M.n
    M.V+=list(Q.reshape(-1,3)); M.UV+=list(luv.reshape(-1,2)); M.part+=['lining']*(4*(K+1)); M.n+=4*(K+1); le={}
    for q,r in enumerate(lin_rows):
        if r in ext: 
            p=np.array(M.V[ext[r]]); o=p-[XC,p[1],zc[r]]; p=p-o/np.linalg.norm(o)*(.007+.004*q); M.V.append(p); M.UV.append(luv[q,k1]); M.part.append('lining'); le[q]=M.n; M.n+=1
    for q in range(3):
        for k in range(K):
            a,b,c,d=li[q,k],li[q,k+1],li[q+1,k+1],li[q+1,k]
            if k==k1: a=le.get(q,a); d=le.get(q+1,d)
            M.F+=[(a,d,c),(a,c,b)]
    for k in range(K):  # the hem's edge
        a,b=idx[-1,k],idx[-1,k+1]
        c,d=li[0,k+1],li[0,k]
        if k==k1: a=ext[n-1]; d=le[0]
        M.F+=[(a,d,c),(a,c,b)]
    def wall(o,l,flip):  # the slit's edges
        for i in range(len(o)-1):
            a,b,c,d=o[i],l[i],l[i+1],o[i+1]
            for f in ((a,b,c),(a,c,d)): M.F.append(f[::-1] if flip else f)
    rr=[n-1,n-2,n-3,first] 
    L=lambda e,k:[li[0,k] if not e else le[0],li[1,k] if not e else le[1],li[2,k] if not e else le[2],li[3,k]]
    wall([idx[r,0] for r in rr],L(0,0),True); wall([idx[r,K] for r in rr],L(0,K),False)
    wall([idx[r,k1] for r in rr],L(0,k1),False); wall([ext.get(r,idx[r,k1]) for r in rr],L(1,k1),True)
    return idx,uv
TI,TUV=torso()

# ---- sleeves -----------------------------------------------------------------------------------------
SUV=(6,422,334,618)
CUFF=.268
def sleeve(sg):
    r0,r1,c0,c1=AH[sg]; side='Left' if sg>0 else 'Right'
    # the armhole's edge, walked from the bottom row's front corner round the arm
    loop=[(r1,c) for c in range(c0,c1+1)]+[(r,c1) for r in range(r1-1,r0,-1)]+[(r0,c) for c in range(c1,c0-1,-1)]+[(r,c0) for r in range(r0+1,r1)]
    P0=np.array([TP[r,c] for r,c in loop]); C0=P0.mean(0)
    a=J[side+'Arm']; b=J[side+'Hand']; ax=(b-a)/np.linalg.norm(b-a); L=np.linalg.norm(b-a)
    zax=np.array([0,0,1.]); u=np.cross(ax,zax); u/=np.linalg.norm(u); u*=np.sign(u[1]) ; w=np.cross(u,ax); w*=np.sign(w[2])
    q=P0-C0; phi0=np.arctan2(q@w,q@u)  # 0 = top, + = front
    if sg>0: pass
    n=len(loop); o=np.argsort((phi0+np.pi)%(2*np.pi)); loop=[loop[i] for i in o]; P0=P0[o]; phi0=np.sort((phi0+np.pi)%(2*np.pi))-np.pi
    ts=np.array([.055,.095,.128,.160,.195,.222,.240]); rows=[P0]
    ph1=np.linspace(-np.pi,np.pi,n+1)[:-1]
    ph1+=np.angle(np.exp(1j*(phi0-ph1)).mean())
    dphi=np.angle(np.exp(1j*(phi0-ph1)))
    for i,t in enumerate(ts):
        k=min(1,(i+1)/4); ph=ph1+dphi*(1-k); c=a+ax*t; 
        tilt=(1-k)*.35  # the first rings still lean toward the armhole
        dirs=np.cos(ph)[:,None]*(u+ax*tilt*0)+np.sin(ph)[:,None]*w
        T,_,_=rays(np.tile(c,(n,1)),dirs,*CLOTH,.012,.12,False); T[T>.098]=np.nan
        rows.append((c,dirs,T))
    T=fill(np.array([r[2] for r in rows[1:]])); T=smooth(T,1,1)
    G=[P0]+[r[0]+r[1]*T[i][:,None] for i,r in enumerate(rows[1:])]
    # medial side near the armpit stays outside the chest
    for i in (1,2):
        x=G[i][:,0]*sg; G[i][:,0]=sg*np.maximum(x,.128+.006*i)
    G[1]=G[1]*.75+(P0*.55+G[2]*.45)*.25
    # the cuff: a turned-up band 4 mm proud of the sleeve, then the lining going back in
    end=T[-1]; e0=smooth(end[None]*1.0,3)[0]; dirs=rows[-1][1]
    for t,off in ((.2405,.0045),(CUFF,.0085),(CUFF+.0005,.0015),(.250,-.006),(.215,-.012)): G.append(a+ax*t+dirs*(e0+off)[:,None])
    G=np.array(G); rl=arclen(G); rl[-2:]=rl[-3]+[.006,.012]
    cols=np.r_[phi0,phi0[0]+2*np.pi]; cols=np.linspace(0,1,n+1)
    uv=uvrect(*SUV,rl,cols)
    if sg<0: uv=uv.copy()
    i=M.grid(G[1:],uv[1:],'sleeve',flip=(sg>0))
    # stitch the armhole: the torso's own edge with the sleeve's UVs, so the seam of cloth is a seam of paint
    j=np.arange(n+1)+M.n; M.V+=list(np.concatenate([P0,P0[:1]])); M.UV+=list(uv[0]); M.part+=['sleeve']*(n+1); M.n+=n+1
    for k in range(n):
        A,B,C,D_=j[k],j[k+1],i[0,k+1],i[0,k]
        for f in ((A,D_,C),(A,C,B)): M.F.append(f[::-1] if sg>0 else f)
    return G
SG={s:sleeve(s) for s in (1,-1)}

# ---- belt --------------------------------------------------------------------------------------------
def belt():
    y=[.480,.4785,.464,.449,.434,.4205,.419]; off=[-.006,.0045,.0085,.0065,.0085,.0045,-.006]; P=[]
    for yy,o in zip(y,off):
        O=np.tile([XC,.449,.012],(K,1)); t,_,_=rays(O,D,*CLOTH,.03,.2,False)
        a=smooth(fill(t[None]),4)[0]-.0065+o; P.append(np.stack([XC+a*D[:,0],np.full(K,yy),.012+a*D[:,2]],1))
    P=np.array(P); M.grid(P,uvrect(6,342,626,392,arclen(P),arcw(P)),'belt'); return P
BP=belt()
def box(c,x,y,z,hx,hy,hz,uv,part,bev=.35):
    """A bevelled plate: x right, y up, z out."""
    f=[(-1,-1),(0,-1),(1,-1),(1,0),(1,1),(0,1),(-1,1),(-1,0)]; rows=[]
    for s,o in ((1.,-1.),(1.,.35),(1-bev,1.)): rows.append([c+x*hx*a*s+y*hy*b*s+z*hz*o for a,b in f])
    P=np.array(rows); x0,y0,x1,y1=uv; m=np.array([(x0+x1)/2,(y0+y1)/2]); h_=np.array([x1-x0,y1-y0])/2; fr=[1.,.86,.62]
    U=np.array([[m+h_*q*np.array([a,-b]) for a,b in f+f[:1]] for q in fr]); i=M.grid(P,U,part,flip=True); M.fan(list(i[2]),c+z*hz,m,part,flip=True)
def on_belt(deg,y,out):
    t=np.radians(deg); d=np.array([np.sin(t),0,np.cos(t)]); k=np.interp(deg,ang,np.arange(K)); a=int(k); f=k-a; p=BP[3,a]*(1-f)+BP[3,a+1]*f; p=p.copy(); p[1]=y; return p+d*out,d
c,d=on_belt(35,.449,.004); X=np.cross([0,1,0],d); Yv=np.array([0,1.,0])
box(c,X,Yv,d,.021,.026,.0075,(166,700,202,742),'buckle')
c2,d2=on_belt(39,.395,.0035); lean=np.array([0,1.,0])
box(c2,np.cross([0,1,0],d2),lean,d2,.0105,.034,.0062,(206,700,226,764),'strap',.3)

# ---- legs --------------------------------------------------------------------------------------------
def leg(sg):
    side='Left' if sg>0 else 'Right'; K_=16; ph=np.linspace(-np.pi,np.pi,K_+1)[:-1]  # 0 = front, + = outward
    d=np.stack([np.sin(ph)*sg,0*ph,np.cos(ph)],1); hip,kn,an=J[side+'UpLeg'],J[side+'Leg'],J[side+'Foot']
    y=np.array([.425,.385,.345,.305,.272,.247,.225,.203,.183,.166,.152,.146,.146]); xc=np.interp(y,[.09,.222,.40],[.112,.099,.066])*sg; zz=np.interp(y,[.09,.222,.40],[.012,.018,.014]); T=[]
    for a,b,c_ in zip(y,xc,zz):
        t,_,_=rays(np.tile([b,a,c_],(K_,1)),d,*CLOTH,.02,.16,False); mx=np.where(d[:,0]*sg<-1e-3,(abs(b)-.0015)/np.maximum(-d[:,0]*sg,1e-3),9); t=np.minimum(t,mx); T.append(t)
    T=np.array(T); T[:3]=np.nan; T=fill(T); top=T[3].copy(); T[0]=np.minimum(top*.82,.07);T[1]=np.minimum(top*.92,.078);T[2]=np.minimum(top*.97,.082)
    for r in range(3):
        mx=np.where(d[:,0]*sg<-1e-3,(abs(xc[r])+.004)/np.maximum(-d[:,0]*sg,1e-3),9); T[r]=np.minimum(T[r],mx)
    T=smooth(T,1,0); T[10]=T[9]*.93; T[11]=T[9]*.80; T[12]=T[9]*.60
    P=np.array([np.stack([xc[r]+d[:,0]*T[r],np.full(K_,y[r]),zz[r]+d[:,2]*T[r]],1) for r in range(len(y))])
    M.grid(P,uvrect(340,422,630,592,arclen(P),np.linspace(0,1,K_+1)),'leg',flip=(sg<0))
    # boot: a turned-down cuff, the shaft, then the foot sampled from the ankle outward
    cx,cz=an[0]*.5+.5*.117*sg,.012
    def rad(c0,dirs,tmax=.2,cl=CLOTH): t,_,_=rays(np.tile(c0,(K_,1)),dirs,*cl,.01,tmax,False); return t
    cu=smooth(fill(rad([cx,.128,cz],d)[None]),2)[0]; sh=smooth(fill(np.array([rad([cx,v,cz],d) for v in(.088,.076)])),1)
    rows=[]; 
    def add(yv,r): rows.append(np.stack([cx+d[:,0]*r,np.broadcast_to(yv,(K_,)).copy(),cz+d[:,2]*r],1))
    notch=np.exp(-(ph/.30)**2)  # the V cut at the front of the cuff
    add(.150,cu*.80); add(.154,cu*.93); add(.151,cu*1.0); add(.126,cu*1.02); add(.101+.020*notch,cu*1.05); add(.0995+.020*notch,cu*.96); add(.104+.016*notch,sh[0]*.99)
    add(.086,sh[0]); add(.074,sh[1])
    c0=np.array([cx,.045,cz]); E=[]
    for el in (26,12,1,-12):
        e=np.radians(el*(.40+.60*(1+np.cos(ph))/2) if el>0 else el)[...,None] if el>0 else np.radians(el); dd=d*np.cos(e)+np.array([0,1,0])*np.sin(e); t=rad(c0,dd); E.append((dd,t))
    TT=smooth(fill(np.array([e[1] for e in E])),1)
    for (dd,_),t in zip(E,TT): rows.append(c0+dd*t[:,None])
    base=np.linalg.norm((rows[-1]-c0)[:,[0,2]],axis=1); wide=np.linalg.norm((rows[-2]-c0)[:,[0,2]],axis=1); sole=np.maximum(base,wide)
    rows[-1][:,1]=.0215
    def srow(yv,r): rows.append(np.stack([cx+d[:,0]*r,np.full(K_,yv),cz+d[:,2]*r],1))
    r_=np.linalg.norm((rows[-1]-c0)[:,[0,2]],axis=1); r_=np.maximum(r_,wide*.985); rows[-1][:,[0,2]]=np.stack([cx+d[:,0]*r_,cz+d[:,2]*r_],1)
    srow(.0185,r_+.0045); srow(.004,r_+.0045); srow(0.,r_*.96)
    P=np.array(rows); i=M.grid(P,uvrect(340,600,630,762,arclen(P),np.linspace(0,1,K_+1)),'boot',flip=(sg<0)); M.fan(list(i[-1]),[cx,0,cz+.02],(485,766),'boot',flip=(sg<0))
for s in (1,-1): leg(s)

# ---- hands (built in the hand bone's own space: x palm, y fingers, z thumb) ----------------------------
def hand(sg):
    n='Left' if sg>0 else 'Right'; b=BIND[NAMES.index(n+'Hand')]; plate=.0015*sg if sg>0 else -.0035; K_=14
    # y, half width front (+z), half width back (-z), half thickness
    prof=[(-.035,.024,.024,.021),(-.006,.026,.026,.0195),(.012,.031,.031,.0185),(.030,.034,.034,.0175),(.046,.0335,.0345,.0165),(.057,.0325,.0345,.0155),(.069,.032,.034,.0145),(.081,.031,.033,.0138),(.092,.029,.0315,.013),(.102,.0265,.029,.0118),(.110,.021,.0235,.009)]
    ph=np.linspace(0,2*np.pi,K_+1)[:-1]+np.pi/K_*0; rows=[]
    for y,zf,zb,hx in prof:
        cx=np.cos(ph); sn=np.sin(ph); sq=lambda v,p:np.sign(v)*np.abs(v)**p
        z=np.where(sn>0,zf,zb)*sq(sn,.8); x=hx*sq(cx,.8)
        rows.append(np.stack([plate+x*-sg,np.full(K_,y)+np.where(y>.1,-.006*(np.abs(sn)**2),0),z-.001],1))
    P=np.array(rows); W=lambda p:(p*100)@b[:3,:3].T+b[:3,3]
    uv=uvrect(6,626,160,760,arclen(P),np.linspace(0,1,K_+1)); i=M.grid(W(P),uv,'hand',flip=(sg>0)); M.fan(list(i[-1]),W(np.array([plate,.1145,-.002])),(83,764),'hand',flip=(sg>0))
    # thumb: from the side of the palm, forward and a little toward the fingers; it ends at the knuckles
    k=8; q=np.linspace(0,2*np.pi,k+1)[:-1]; base=np.array([plate+.003*sg,.016,.020]); dr=np.array([.20*sg,.62,.76]); dr/=np.linalg.norm(dr); e1=np.array([1.,0,0])*sg; e1-=dr*(e1@dr); e1/=np.linalg.norm(e1); e2=np.cross(dr,e1)*sg
    tr=[]
    for s_,r in ((0,.0135),(.014,.0130),(.026,.0122),(.037,.0110),(.0445,.0072)): tr.append(base+dr*s_+(np.cos(q)[:,None]*e1*.92+np.sin(q)[:,None]*e2)*r)
    T=np.array(tr); uv=uvrect(166,626,226,690,arclen(T),np.linspace(0,1,k+1)); i=M.grid(W(T),uv,'thumb',flip=(sg>0)); M.fan(list(i[-1]),W(base+dr*.0472),(196,694),'thumb',flip=(sg>0))
for s in (1,-1): hand(s)

# ---- scarf -------------------------------------------------------------------------------------------
def cowl():
    n=32; a=np.linspace(-np.pi,np.pi,n+1)[:-1]; d=np.stack([np.sin(a),0*a,np.cos(a)],1); f=(1+np.cos(a))/2
    top=np.interp(np.abs(np.degrees(a)),[0,30,60,90,120,150,180],[.722,.728,.746,.755,.758,.764,.766]); bot=np.interp(np.abs(np.degrees(a)),[0,30,60,90,120,150,180],[.637,.655,.684,.701,.680,.658,.655])
    fr=np.array([0,.12,.28,.43,.56,.70,.86,1.]); T=[]
    for q in fr:
        y=top+(bot-top)*(q*.96+.02); t,I,_=rays(np.stack([0*y,y,0*y-.005],1),d,*SCARF,.03,.2,False); T.append(t)
    T=np.array(T); T[T<.06]=np.nan; T=smooth(fill(T),1)
    # two soft wraps: exaggerate the fold between them a little
    prof=np.array([-.006,.000,.0025,-.0015,-.0045,.001,.0025,-.004])[:,None]
    T=T+prof; rows=[]
    P=lambda y,r:np.stack([d[:,0]*r,y,-.005+d[:,2]*r],1)
    inner=np.minimum(T[0]*.72,.085)
    rows=[P(top-.030,inner*.86),P(top-.004,inner)]+[P(top+.004+(bot-top)*q,T[i]) for i,q in enumerate(fr)]+[P(bot+.004,T[-1]*.90),P(bot+.030,T[-1]*.78)]
    G=np.array(rows); rl=arclen(G); M.grid(G,uvrect(642,344,1018,470,rl,arcw(G)),'cowl'); return G
CP=cowl()
def tail(x0,x1,y0,y1,wid0,wid1,zoff,part,uvb,flare,tip):
    """A flat closed ribbon lying on the back: 6 across (4 outside, 2 inside edge bevels)."""
    s=np.linspace(0,1,10); rows=[]
    for q in s:
        y=y0+(y1-y0)*q; x=x0+(x1-x0)*q; w=(wid0+(wid1-wid0)*q)/2; 
        xs=np.array([-1,-.62,0,.62,1,.55,-.55])*w; out=np.array([.35,1,1.12,1,.35,-1,-1])*.0068
        z=[]
        for X_ in x+xs:
            yy=np.clip(y,.30,.70); t=np.interp(yy,ys[::-1],np.interp(np.degrees(np.arctan2(X_,-.09))%360,(ang[:]%360)[np.argsort(ang%360)],np.zeros(K)) if False else ys[::-1]*0) if False else 0
            z.append(back(X_,y))
        z=np.array(z); z=np.minimum(z,z.mean()+.004); base=z*.5+z.mean()*.5
        rows.append(np.stack([x+xs,y+0*xs+(tip*np.array([-.5,-.1,.55,-.1,-.5,-.1,-.1]) if q==1 else 0),base-zoff-out-flare*q**2],1))
    P=np.array(rows)[:,::-1]; n=7; x0_,y0_,x1_,y1_=uvb
    c=np.array([0,.10,.5,.92,1.38,1.84,1.94]); c=np.r_[0,.9,1.85,2.0,2.35,2.75,3.1,3.2]; c=c/c[-1]
    uv=np.zeros((10,n+1,2)); uv[:,:,0]=x0_+(x1_-x0_)*s[:,None]; uv[:,:,1]=y0_+(y1_-y0_)*c[None]
    i=M.grid(P,uv,part); M.fan(list(i[-1]),P[-1].mean(0)+[0,.004,0],uv[-1].mean(0),part); return P
def back(x,y):
    r=np.interp(y,ys[::-1],np.arange(len(ys))[::-1]); r0=int(min(r,len(ys)-2)); f=r-r0
    def z(row): 
        b=np.r_[TP[row,26:],TP[row,:7]]; o=np.argsort(b[:,0]); return np.interp(x,b[o,0],b[o,2])
    v=z(r0)*(1-f)+z(r0+1)*f
    if .419<y<.48: v-=.004
    return v
def relax(pick,it,lam=.5):
    V=np.array(M.V); F=np.array(M.F); i,inv=weld(V); W_=V[i]; f=inv[F]; n=len(W_); E=np.unique(np.sort(np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]),1),axis=0)
    k=pick(W_)*lam; deg=np.maximum(np.bincount(E.ravel(),minlength=n),1)[:,None]
    for _ in range(it):
        s=np.zeros_like(W_); np.add.at(s,E[:,0],W_[E[:,1]]); np.add.at(s,E[:,1],W_[E[:,0]]); W_=W_+k[:,None]*(s/deg-W_)
    M.V=list(W_[inv])
def finish(name='body'):
    loops=np.concatenate([[TP[r,c] for r in range(a,b+1) for c in (c0,c1)]+[TP[r,c] for c in range(c0,c1+1) for r in (a,b)] for a,b,c0,c1 in AH.values()])
    part=np.array(M.part); cloth=np.isin(part,['torso','sleeve']); ok_=weld(np.array(M.V))[0]
    relax(lambda W_:np.where(cloth[ok_],np.clip(1.35-np.linalg.norm(W_[:,None]-loops[None],axis=2).min(1)/.03,0,1),0),5)
    F=np.array(M.F); u,f=np.unique(F,return_inverse=True); F=f.reshape(-1,3); M.V=[M.V[i] for i in u]; M.UV=[M.UV[i] for i in u]; M.part=[M.part[i] for i in u]; M.F=[tuple(t) for t in F]
    np.savez(name+'.npz',V=np.array(M.V),UV=np.array(M.UV)/1024,F=F,part=np.array(M.part))
if __name__=='__main__':
    T1=tail(.052,.070,.680,.375,.052,.066,.006,'tail1',(642,476,1018,566),.004,.022)
    T2=tail(.040,.034,.678,.440,.044,.052,-.001,'tail2',(642,570,1018,652),.002,.018)
    finish(); V=np.array(M.V); F=np.array(M.F); p=np.array(M.part); 
    for q in dict.fromkeys(p): print(q,(p[F[:,0]]==q).sum(),end='; ')
    print(len(V),len(F))
    i,inv=weld(V); N=vnormals(V[i],inv[F])[inv]; col=np.zeros((1024,1024,3))+.8
    P=dict(V=V,N=N,UV=np.array(M.UV)/1024,F=F)
    vs=[(0,0,(0,.5,0),.42),(35,15,(.05,.5,0),.42),(180,10,(0,.5,0),.42),(90,0,(0,.5,0),.42),(20,15,(.1,.1,0),.3),(90,0,(.1,.1,0),.3),(180,0,(.1,.1,0),.3),(70,10,(.26,.42,0),.24)]
    r=[view([P],y,pi,W=440,center=c,size=z,clay=True,outline=o,ss=1) for o in (.012,) for y,pi,c,z in vs]; sheet([r[:4],r[4:]],'r/bd.png')
    A=V[F[:,0]]; print('degenerate',(np.linalg.norm(np.cross(V[F[:,1]]-A,V[F[:,2]]-A),axis=1)<1e-9).sum(),'nan',np.isnan(V).sum())
    # winding: every part should enclose a positive volume
    for q in dict.fromkeys(p):
        for sd in (1,-1):
            f=F[(p[F[:,0]]==q)&((V[F].mean(1)[:,0]*sd)>0)]; o=V[f].reshape(-1,3).mean(0) if len(f) else 0
            if len(f): print(q,sd,round(1e6*np.einsum('ij,ij->i',V[f[:,0]]-o,np.cross(V[f[:,1]]-o,V[f[:,2]]-o)).sum()/6),end=' | ')
