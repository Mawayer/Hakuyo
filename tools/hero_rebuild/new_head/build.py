"""The hero's head (D212): pack 45's test model (hair, face shape) on his own body, by the approved drawing and Lior's notes on seven boards.

    git cat-file blob b53556e9e1db5784f304d114c39060c54cada856 > body.glb         # hero.glb of 9b00be3: the body and bones
    HERO=body.glb python tools/hero_rebuild/new_head/build.py <name>              # writes <name>.glb, <name>.png and <name>_look.png

Then copy the two over assets/characters/hero/hero.glb and hero_Material_0_baseColor.png, import in Godot, and run
tools/gear_art/make_props.py and fitted.py, which fit hats and helmets to the hair, then clear_paint.py, which keeps armor paint off the head,
and portrait.py for the HUD. It marks skin and hair itself: don't run mark.py on the result.
locks.py holds the locks, h.py reads models, r.py draws them. About 35 seconds. Needs numpy and Pillow."""
from r import *
from PIL import ImageFilter, ImageDraw
P_=dict(lift=.62, scale=1.045, hair_gain=1.0)
ss_=lambda a,b,t:(lambda q:q*q*(3-2*q))(np.clip((t-a)/(b-a),0,1))
s2=lambda h:np.array([int(h[i:i+2],16) for i in(0,2,4)])/255.
def vn(V,F,inv):
    """normals shared by every copy of a point, weighted by the angle"""
    A=V[F]; n=np.cross(A[:,1]-A[:,0],A[:,2]-A[:,0]); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12); N=np.zeros((inv.max()+1,3))
    for k in range(3):
        a=A[:,(k+1)%3]-A[:,k]; b=A[:,(k+2)%3]-A[:,k]; t=np.arccos(np.clip((a*b).sum(1)/np.maximum(np.linalg.norm(a,axis=1)*np.linalg.norm(b,axis=1),1e-12),-1,1)); np.add.at(N,inv[F[:,k]],n*t[:,None])
    N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12); return N[inv]
def skull(V,which):
    """the hair's side outline after the drawing: a round, deeper back, a domed crown, and a fringe that stands out less"""
    x,y,z=V.T; k=np.where(z<0,np.interp(y,[.77,.80,.84,.88,.96,1.08,1.18],[.88,.93,1.03,1.12,1.18,1.20,1.24]),np.interp(y,[.86,.93,1.0,1.08,1.12,1.16,1.185],[1.,.96,.94,.94,.90,.80,.62])); k=1+(k-1)*ss_(.0,.05,np.abs(z)); V[which,2]=(z*k)[which]
def settle(V,which,T,log):
    """the model's own hair has tufts that stand straight out at the sides: lay them back on the hair's round and let them hang"""
    at=shell(T); A,E=np.meshgrid(np.arange(-180,180,6),np.arange(-48,78,6)); R=at(A.ravel(),E.ravel()).reshape(A.shape); m=np.empty_like(R)
    for i in range(R.shape[0]):
        for j in range(R.shape[1]): m[i,j]=np.percentile(R[max(0,i-3):i+4][:,np.arange(j-5,j+6)%R.shape[1]],45)
    d=V-C0; r=np.linalg.norm(d,axis=1); el=np.degrees(np.arcsin(np.clip(d[:,1]/r,-1,1))); az=np.degrees(np.arctan2(d[:,0],d[:,2])); fi=np.clip((el+48)/6,0,R.shape[0]-1.001); fj=((az+180)/6)%R.shape[1]; i=fi.astype(int); j=fj.astype(int); a=fi-i; b=fj-j; j1=(j+1)%R.shape[1]
    s=(m[i,j]*(1-b)+m[i,j1]*b)*(1-a)+(m[i+1,j]*(1-b)+m[i+1,j1]*b)*a; x=np.maximum(r-s-.004,0)*which*ss_(35,55,np.abs(az))*ss_(62,45,el)
    if log: print('tufts laid back, mm: most %.0f, points over 10 mm %d'%(x.max()*1000,(x>.010).sum()))
    V-=d/r[:,None]*(x*.88)[:,None]; V[:,1]-=x*.75; return x
# the drawing's side line, from the bridge of the nose to the lip: height in the guide, and how far forward it lies there
NOSE=([.8000,.8230,.8320,.8395,.8450,.852,.860,.868,.8770,.890],[.1823,.1930,.1990,.2050,.2085,.2005,.1935,.1875,.1814,.1830])
def nose(V,which):
    """a small nose that rises from the bridge in one slope and ends in a tip that turns up a little"""
    x,y,z=V.T; near=which&(np.abs(x)<.03)&(z>.13)&(y>.806)&(y<.885); c=near&(np.abs(x)<.0125); o=np.argsort(y[c]); u,i_=np.unique(y[c].round(3),return_inverse=True); m=np.zeros(len(u)); np.maximum.at(m,i_,z[c]); f=np.exp(-(np.abs(x)/.0155)**2.4)
    V[near,2]=(z+(np.interp(y,*NOSE)-np.interp(y,u,m))*f)[near]
    # the test model has a small ledge under its own mouth, which catches ink, and a point on its chin: one round front from the lip down
    x,y,z=V.T.copy(); a=np.abs(x); q=which&(a<.062)&(z>.11)&(y>.755)&(y<.812); k=ss_(.062,.036,a)*ss_(.812,.804,y)*ss_(.11,.13,z)
    V[q,2]=(z*(1-k)+(np.interp(y,[.755,.765,.775,.785,.795,.805,.823],[.128,.147,.1615,.1730,.1808,.1862,.193])-8*x*x)*k)[q]
    x,y,z=V.T.copy(); a=np.radians(TILT); q=which&(np.abs(x)<.085)&(z>.060)&(y>.745)&(y<.800); V[q,1]=np.maximum(y,(EDGE[0]+EDGE[1]*x*x+z*np.sin(a))/np.cos(a))[q]  # its lower edge is the drawing's curve, and nothing under it shows below that
# the drawing's jaw: half its width at a height above the chin, both as a share of the head's height (its turnaround, made up to 7 mm
# fuller on each side low down: Lior wants the chin chubby). It is fitted as the camera over his shoulder sees it, TILT degrees from above, because a chin looks sharper from there
EDGE=(.7180,3.5); CHIN=.765; HEAD=1.2-CHIN; TILT=12.; JAW=([0,.004,.01,.02,.035,.05,.07,.09,.11,.13,.15,.17,.20],[.020,.055,.080,.112,.150,.184,.219,.246,.265,.278,.288,.296,.303])
def split(V,UV,inv,F,sel):
    """each chosen face in four, its neighbours cut to match: enough points for a round cheek. Gives the new arrays and each face's parent"""
    w=inv[F]; key=lambda a,b:(min(a,b),max(a,b)); cut={key(w[t,k],w[t,(k+1)%3]) for t in np.flatnonzero(sel) for k in range(3)}; ids={}; mid={}; V=list(V); UV=list(UV); inv=list(inv); G=[]; par=[]; top=max(inv)+1
    def m(a,b):
        k=key(a,b)
        if k not in mid:
            q=key(inv[a],inv[b]); ids.setdefault(q,top+len(ids)); mid[k]=len(V); V.append((V[a]+V[b])/2); UV.append((UV[a]+UV[b])/2); inv.append(ids[q])
        return mid[k]
    for t,f in enumerate(F):
        c=[key(w[t,k],w[t,(k+1)%3]) in cut for k in range(3)]; s=sum(c); f=list(f)
        if s==0: o=[f]
        elif s==3: a,b,d=f; x,y,z=m(a,b),m(b,d),m(d,a); o=[[a,x,z],[x,b,y],[z,y,d],[x,y,z]]
        elif s==1: k=c.index(True); a,b,d=f[k],f[(k+1)%3],f[(k+2)%3]; x=m(a,b); o=[[a,x,d],[x,b,d]]
        else: k=(c.index(False)+1)%3; a,b,d=f[k],f[(k+1)%3],f[(k+2)%3]; x,y=m(a,b),m(b,d); o=[[a,x,d],[x,y,d],[x,b,y]]
        G+=o; par+=[t]*len(o)
    return np.array(V),np.array(UV),np.array(inv),np.array(G),np.array(par)
def even(V,which,log):
    """the test model's eyes are carved in steps, which break the lids and the cheek's line from the side: lay the face on one smooth surface"""
    x,y,z=V.T.copy(); a=np.arctan2(x,z+.03); r=np.hypot(x,z+.03); B=lambda a,y:np.stack([a**(2*i)*((y-.89)/.1)**j for i in range(4) for j in range(4)],1)
    q=which&(np.abs(a)<1.12)&(y>.79)&(y<1.0)&(z>.03)&~((np.abs(x)<.030)&(y<.89)); 
    for _ in range(8): k=np.linalg.lstsq(B(a[q],y[q]),r[q],rcond=None)[0]; d=r-B(a,y)@k; q&=np.abs(d)<max(.0045,2.2*np.std(d[q]))
    w=which*(z>.03)*ss_(1.12,1.0,np.abs(a))*ss_(.812,.832,y)*ss_(1.0,.985,y)*ss_(.024,.014,np.abs(d))*(1-ss_(.034,.018,np.abs(x))*ss_(.893,.880,y)); 
    if log: print('steps laid flat, mm: mean %.1f, most %.1f, points %d'%(np.abs(d*w)[w>.5].mean()*1000,np.abs(d*w).max()*1000,(w>.5).sum()))
    r=r-d*w; V[:,0]=np.where(w>0,r*np.sin(a),x); V[:,2]=np.where(w>0,r*np.cos(a)-.03,z)
def jaw(V,which,F,inv):
    """the chin rises, the lower face is smoothed round, its cheeks fill out, and its outline is fitted to the drawing's; the neck and the ears stay"""
    x,y,z=V.T.copy(); ear=ss_(.785,.815,y)*ss_(.060,.020,z)*ss_(.125,.150,np.abs(x)); out=ss_(.050,.082,np.hypot(x,z))*(1-ear); V[which,1]=(y+(CHIN-.751)*ss_(.715,.745,y)*(1-ss_(.765,.86,y)))[which]
    lobe=ss_(.798,.818,y)*ss_(.088,.060,z)*ss_(.106,.120,np.abs(x))  # the ear and its lobe keep their shape
    n=inv.max()+1; E=np.unique(np.sort(np.vstack([inv[F[:,[0,1]]],inv[F[:,[1,2]]],inv[F[:,[2,0]]]]),axis=1),axis=0); deg=np.bincount(E.ravel(),minlength=n); W=np.zeros((n,3)); W[inv]=V; k=np.zeros(n); k[inv]=out*(1-lobe)*ss_(.872,.840,V[:,1])*ss_(-.035,.005,z)*which; k=k[:,None]
    def smooth(W,times):
        for i in range(2*times):
            s=np.zeros((n,3)); np.add.at(s,E[:,0],W[E[:,1]]); np.add.at(s,E[:,1],W[E[:,0]]); W=W+k*(.55 if i%2==0 else -.57)*np.where(deg[:,None]>0,s/np.maximum(deg,1)[:,None]-W,0)
        return W
    W=smooth(W,10); X,Y,Z=W.T; b=np.exp(-((np.abs(X)-.082)/.040)**2-((Y-.806)/.028)**2)*(Z>.03)*k[:,0]; W=W+CHEEK/1000*b[:,None]*np.stack([np.sign(X)*.55,-.15*np.ones(n),.80*np.ones(n)],1)
    f=inv[F[(ear[F]<.02).all(1)&(z[F]>.0).all(1)]]; ca,sa=np.cos(np.radians(TILT)),np.sin(np.radians(TILT)); front=np.unique(f); up=lambda W:W[:,1]*ca-W[:,2]*sa; lo=up(W)[front][np.hypot(W[front,0],W[front,2])>.09].min(); hs=np.arange(.004,.215,.008)*HEAD; goal=np.interp(hs/HEAD,*JAW)*HEAD
    o_=np.zeros(n); o_[inv]=out*which
    def widths(W):
        u=up(W); lo=u[front][np.hypot(W[front,0],W[front,2])>.09].min(); P=W[f]; U=u[f]; o=[]
        for h in lo+hs:
            m=0.
            for i,j in((0,1),(1,2),(2,0)):
                c=(U[:,i]-h)*(U[:,j]-h)<0
                if c.any(): m=max(m,np.abs(P[c,i,0]+(P[c,j,0]-P[c,i,0])*((h-U[c,i])/(U[c,j]-U[c,i]))).max())
            o.append(m)
        return np.array(o),lo
    first,_=widths(W); K=np.ones(len(hs))
    for i in range(14):
        a,lo=widths(W); r=np.clip(goal/np.maximum(a,.004),.85,1.18); r=np.convolve(np.pad(r,1,'edge'),[.25,.5,.25],'valid'); r=1+(r-1)*ss_(.225*HEAD,.16*HEAD,hs); q=np.interp(up(W)-lo,hs,r,right=1.); W=W.copy(); W[:,0]*=1+(q-1)*o_
        if i in(4,9): W=smooth(W,1)
    now,_=widths(W); V[which]=W[inv][which]; g=lambda a:(a[::3]*1000).round().astype(int); print('jaw as seen, mm: before',g(first),'goal',g(goal),'now',g(now))
CHEEK=6.5
C0=np.array([0,.93,-.01])
def shell(P):
    """how far the hair reaches from the middle of the head in every direction: 5 degree steps"""
    b=np.random.default_rng(3).dirichlet([1,1,1],60); q=np.einsum('kc,tcj->tkj',b,P).reshape(-1,3)-C0; r=np.linalg.norm(q,axis=1); el=np.degrees(np.arcsin(q[:,1]/r)); az=np.degrees(np.arctan2(q[:,0],q[:,2])); A=np.zeros((72,37)); np.maximum.at(A,(np.floor((az+180)/5).astype(int)%72,np.clip(np.floor((el+92.5)/5).astype(int),0,36)),r)
    for _ in range(12):
        h=A==0
        if not h.any(): break
        n=np.zeros_like(A); s=np.zeros_like(A)
        for d,ax in((1,0),(-1,0),(1,1),(-1,1)): R_=np.roll(A,d,ax); g=R_>0; n+=g; s+=R_*g
        A[h&(n>0)]=(s/np.maximum(n,1))[h&(n>0)]
    W=(np.roll(A,1,0)+2*A+np.roll(A,-1,0))/4; W[:,1:-1]=(W[:,:-2]+2*W[:,1:-1]+W[:,2:])/4; A=np.maximum(W,A*.985)
    def at(az,el):
        u=(np.asarray(az)+180)/5-.5; v=np.clip((np.asarray(el)+92.5)/5-.5,0,35.999); i=np.floor(u).astype(int); j=v.astype(int); f,g=u-i,v-j; a=lambda i,j:A[i%72,j]; return (a(i,j)*(1-f)+a(i+1,j)*f)*(1-g)+(a(i,j+1)*(1-f)+a(i+1,j+1)*f)*g
    return at
# a lock: azimuth and elevation of its root and of its tip in degrees (0 = his face, + = his left), width and thickness in mm,
# how far the root lies above the hair and how far the tip stands off it, in mm
from locks import LOCKS
STRIP=(434,48,530,168)  # one painted lock on the sheet, shared by all of them
INK=((.42,.82),(.72,1.0)); LINE=dict(hair=.52,lock=.25)  # where a lock's line starts and is full, odd and even; how thick the lines are
def lock(at,a0,e0,a1,e1,w,th,off,bend=0,n=6,ink=(.45,.85)):
    t=np.linspace(0,1,n+1)**.9; az=a0+(a1-a0)*t+bend*np.sin(np.pi*t); el=e0+(e1-e0)*t; d=np.stack([np.sin(np.radians(az))*np.cos(np.radians(el)),np.sin(np.radians(el)),np.cos(np.radians(az))*np.cos(np.radians(el))],1); r=at(az,el); r=np.convolve(np.pad(r,2,'edge'),[.1,.2,.4,.2,.1],'valid')+(-th*1.15*(1-t)**2.5+off*t**3)/1000; p=C0+d*r[:,None]
    T=np.gradient(p,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); N=d-(d*T).sum(1,keepdims=True)*T; N/=np.linalg.norm(N,axis=1,keepdims=True); B=np.cross(T,N); W=w/2000*np.interp(t,[0,.2,.42,.65,.85,1],[.30,.78,1.,.80,.40,0]); H=th/1000*np.interp(t,[0,.3,.7,1],[.35,1.,.85,0])
    V=[];Nn=[];U=[]
    for i in range(n): V+=[p[i]-B[i]*W[i]-N[i]*H[i]*.35,p[i]+N[i]*H[i],p[i]+B[i]*W[i]-N[i]*H[i]*.35]; Nn+=[N[i]*.62-B[i]*.78,N[i],N[i]*.62+B[i]*.78]; U+=[(0,t[i]),(.5,t[i]),(1,t[i])]
    V.append(p[-1]); Nn.append(N[-1]*.6+T[-1]*.8); U.append((.5,1)); F=[]
    for i in range(n-1):
        a,b=3*i,3*i+3
        for x,y in((0,1),(1,2),(2,0)): F+=[(a+x,b+x,b+y),(a+x,b+y,a+y)]
    a=3*n-3; F+=[(a+x,3*n,a+y) for x,y in((0,1),(1,2),(2,0))]; F=np.array(F); V=np.array(V); c=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); m=V[F].mean(1)-V.mean(0)
    if (np.einsum('ij,ij->i',c[:2],np.array(Nn)[F[:2]].mean(1))).sum()<0: F=F[:,::-1]
    return V,F,np.array(Nn),np.array(U),np.repeat(ss_(*ink,t),3)[:len(V)]
def sides(a):
    """how many pixels of every face show its front and its back from one direction, for a head on its own"""
    V,F,yaw,pitch=a; W=420; ya,pi=np.radians(yaw),np.radians(pitch); bw=np.array([np.sin(ya)*np.cos(pi),np.sin(pi),np.cos(ya)*np.cos(pi)]); rt=np.array([np.cos(ya),0,-np.sin(ya)]); up=np.cross(bw,rt); q=V-np.array([0,.94,0]); P=np.stack([(q@rt)/.6*W+W/2,W/2-(q@up)/.6*W,q@bw],1)[F]
    ar=(P[:,1,0]-P[:,0,0])*(P[:,2,1]-P[:,0,1])-(P[:,1,1]-P[:,0,1])*(P[:,2,0]-P[:,0,0]); Z=np.full((W,W),-9.); I=np.full((W,W),-1)
    for t in np.flatnonzero(np.abs(ar)>1e-9):
        p=P[t]; x0,x1=max(int(p[:,0].min()),0),min(int(p[:,0].max())+2,W); y0,y1=max(int(p[:,1].min()),0),min(int(p[:,1].max())+2,W)
        if x0>=x1 or y0>=y1: continue
        X,Y=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5); b1=((X-p[0,0])*(p[2,1]-p[0,1])-(Y-p[0,1])*(p[2,0]-p[0,0]))/ar[t]; b2=((p[1,0]-p[0,0])*(Y-p[0,1])-(p[1,1]-p[0,1])*(X-p[0,0]))/ar[t]; b0=1-b1-b2
        z=b0*p[0,2]+b1*p[1,2]+b2*p[2,2]-(1e-4 if ar[t]>0 else 0); m=(b0>=-1e-6)&(b1>=-1e-6)&(b2>=-1e-6)&(z>Z[y0:y1,x0:x1]); Z[y0:y1,x0:x1][m]=z[m]; I[y0:y1,x0:x1][m]=t
    n=np.bincount(I[I>=0],minlength=len(F)); return np.where(ar<0,n,0),np.where(ar>0,n,0)
def outward(V,F,log):
    """a face that shows its back to the outside is drawn as ink: look at the head from 48 directions and turn those faces round"""
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(8) as ex: r=list(ex.map(sides,[(V,F,a,e) for e in (-8,9,28,46) for a in range(0,360,30)]))
    f=sum(a for a,_ in r); b=sum(b for _,b in r); q=(b>f)&(V[F].mean(1)[:,1]>.80); F=F.copy(); F[q]=F[q][:,::-1]
    if log: print('faces turned outward',q.sum())
    return F
def build(out,lift=.52,scale=1.065,log=True):
    g=mesh(G); hm=mesh(H); V=g['POSITION'].astype(float).copy(); F=g['F']; UV=g['TEXCOORD_0'].astype(float); T=g['img']; ce=V[F].mean(1); r_,gg,b_=facecol(g).T
    red=(r_>gg*2)&(r_>b_*1.9)&(r_>.3)&(ce[:,1]<.80); keep=(ce[:,1]>.70)&~red; keep|=(ce[:,1]>.67)&~red&(r_>b_*1.2)&(gg>.4)&(np.hypot(ce[:,0],ce[:,2])<.075)
    _,inv=weld(V); w=inv[F]
    # one piece only: crumbs that hang on nothing are dropped
    c=comps(inv.max()+1,w[keep]); u,n=np.unique(c[w[keep][:,0]],return_counts=True); big=u[n.argmax()]; idx=np.flatnonzero(keep); keep[idx[c[w[idx][:,0]]!=big]]=False
    F=F[keep]; ce=ce[keep]; w=w[keep]; r_,gg,b_=r_[keep],gg[keep],b_[keep]
    skin=(r_>b_*1.10)
    # a lone face of the other kind between its neighbours follows them
    from collections import defaultdict
    E=defaultdict(list)
    for t,f in enumerate(w):
        for k in range(3): E[tuple(sorted((f[k],f[(k+1)%3])))].append(t)
    nb=[[] for _ in F]
    for e in E.values():
        if len(e)==2: nb[e[0]].append(e[1]); nb[e[1]].append(e[0])
    for _ in range(3): m=np.array([np.mean(skin[q]) if q else skin[t] for t,q in enumerate(nb)]); skin=np.where(m>.6,True,np.where(m<.4,False,skin))
    n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); ar=np.linalg.norm(n,axis=1)/2; n/=np.maximum(2*ar[:,None],1e-12)
    # eyes, brows and lashes are not skin coloured: on the front, whatever lies on the face's own surface is face
    az_=np.arctan2(ce[:,0],ce[:,2]+.03); rho=np.hypot(ce[:,0],ce[:,2]+.03); q=skin&(np.abs(az_)<1.15)&(ce[:,1]>.79)&(ce[:,1]<.99)&(n[:,2]>-.1); D_=lambda a,y_:np.stack([np.ones_like(a),a*a,a**4,y_-.88,(y_-.88)**2,(y_-.88)**3,a*a*(y_-.88)],1)
    for _ in range(4): k_=np.linalg.lstsq(D_(az_[q],ce[q,1]),rho[q],rcond=None)[0]; off=rho-D_(az_,ce[:,1])@k_; q&=np.abs(off)<max(.004,2*np.std(off[q]))
    win=(np.abs(az_)<1.05)&(ce[:,1]>.83)&(ce[:,1]<.965)&(n@np.array([0,0,1])>.0); lie=win&(np.abs(off)<.0065); 
    if log: print('on the face by position',(lie&~skin).sum(),'off it',(win&skin&(off>.012)).sum(),'fit mm',np.std(off[q])*1000)
    skin=skin|lie
    for _ in range(2): m=np.array([np.mean(skin[q]) if q else skin[i] for i,q in enumerate(nb)]); skin=np.where(m>.9,True,np.where(m<.1,False,skin))
    # ---- the fringe rises over the eyes, so they show from above as well
    c_=V[F].mean(1); lone=~skin&np.isin(w,np.unique(w[skin])).all(1)&(np.abs(c_[:,0])>.095)&(np.abs(c_[:,0])<.150)&(c_[:,1]>.82)&(c_[:,1]<.862)&(c_[:,2]>.085); skin=skin|lone  # slivers of hair colour that lie in the cheek
    if log: print('slivers on the cheek',lone.sum())
    V,UV,inv,F,par=split(V,UV,inv,F,skin&((c_[:,1]<.838)|((c_[:,1]<.885)&(np.abs(c_[:,0])>.085)&(c_[:,2]>.055)))&(c_[:,1]>.725)&(c_[:,2]>-.01)&(np.hypot(c_[:,0],c_[:,2])>.055)&~((np.abs(c_[:,0])>.112)&(c_[:,2]<.075)&(c_[:,1]>.806))); w=inv[F]; skin,ce,n,ar,r_,gg,b_=(a[par] for a in(skin,ce,n,ar,r_,gg,b_))
    hv=np.unique(F[~skin]); sv=np.unique(F[skin]); only=np.setdiff1d(np.unique(w[~skin]),np.unique(w[skin])); q=np.isin(inv,only)&np.isin(np.arange(len(V)),hv)
    x,y,z=V.T; col=ss_(.016,.045,np.abs(x))*ss_(.165,.125,np.abs(x))*ss_(.06,.11,z); top=1.01; y2=top-(top-y)*(1-(1-lift)*col*ss_(top,top-.05,y)); mid=(1-ss_(.012,.05,np.abs(x)))*ss_(.06,.11,z); y2=np.where(y<top,y2+mid*(top-y)*.26*ss_(top,top-.05,y),y2); V[q,1]=y2[q]
    q=np.isin(inv,only)&(np.abs(V[:,0])>.095)&(np.abs(V[:,0])<.150)&(V[:,1]<.872)&(V[:,1]>.815)&(V[:,2]>.085); V[q]-=np.stack([-.006*np.sign(V[q,0]),0*V[q,1],.016*ss_(.872,.855,V[q,1])],1)  # the tips of its own side hair stay behind the cheek and under the locks
    sk_=np.isin(inv,np.unique(w[skin])); even(V,sk_,log); jaw(V,sk_,F[skin],inv); skull(V,np.isin(inv,only)); laid=settle(V,np.isin(inv,only),V[F[~skin]],log)
    nose(V,np.isin(inv,np.setdiff1d(np.unique(w[skin]),np.unique(w[~skin]))))
    c_=V[F]; lone=~skin&((np.abs(c_[...,0])>.100)&(np.abs(c_[...,0])<.1235)&(c_[...,1]>.826)&(c_[...,1]<.853)&(c_[...,2]>.095)).any(1); skin=skin|lone  # the tips of its side hair that reach onto the cheek
    if log: print('tips on the cheek',lone.sum())
    P0=V.copy()  # guide millimetres, before the scale: the paint uses these
    # ---- texture pieces
    piece=comps(len(V),F); az=np.degrees(np.arctan2(ce[:,0],ce[:,2]+.03)); face=skin&(np.abs(az)<80)&(ce[:,2]>.0)&(n[:,1]>-.80)&(ce[:,1]>.735)&(n[:,2]>-.15); face|=skin&(np.abs(ce[:,0])<.12)&(ce[:,2]>.05)&(ce[:,1]>.75)&(ce[:,1]<.92)
    face|=skin&(np.abs(az)<76)&(ce[:,2]>.03)&(ce[:,1]>.83)&(ce[:,1]<.965)
    # the face keeps only its biggest patch
    wf=w[face]; c=comps(inv.max()+1,wf); u,k=np.unique(c[wf[:,0]],return_counts=True); fi=np.flatnonzero(face); face[fi[c[wf[:,0]]!=u[k.argmax()]]]=False
    charts=[]
    kind=np.where(face,0,np.where(skin,1,2))
    for kd in (1,2):
        sel=np.flatnonzero(kind==kd); pc=comps(len(V),F[sel])
        for p in np.unique(pc[F[sel][:,0]]):
            f=sel[pc[F[sel][:,0]]==p]; uu,loc=np.unique(F[f],return_inverse=True); loc=loc.reshape(-1,3); q_=UV[uu]*1024
            best=min(range(0,90,5),key=lambda a:np.prod(np.ptp(q_@np.array([[np.cos(np.radians(a)),-np.sin(np.radians(a))],[np.sin(np.radians(a)),np.cos(np.radians(a))]]),axis=0))); a=np.radians(best); q_=q_@np.array([[np.cos(a),-np.sin(a)],[np.sin(a),np.cos(a)]]); q_-=q_.min(0)
            if q_[:,0].max()<q_[:,1].max(): q_=q_[:,::-1]
            ctr=ce[f].mean(0)-[0,.95,-.01]; outw=((n[f]*(ce[f]-[0,.95,-.01])).sum(1)@ar[f])/ar[f].sum()/np.linalg.norm(ctr); charts.append((kd,uu,loc,q_*(.6 if outw<.2 else 1.)))
    REG=[(3,773,1021,1021),(640,658,1021,769),(232,626,334,766),(102,48,200,168)]
    def pack(sc,pad=5):
        sky=[[(x0,x1,y0)] for x0,y0,x1,y1 in REG]; res={}
        for i in sorted(range(len(charts)),key=lambda i:-charts[i][3][:,1].max()):
            W0,H0=charts[i][3].max(0)*sc+pad; got=None
            for ri,(x0,y0,x1,y1) in enumerate(REG):
                for rot in(0,1):
                    W_,H_=(H0,W0) if rot else (W0,H0)
                    for a in[t[0] for t in sky[ri]]:
                        if a+W_>x1: continue
                        yy=max(t[2] for t in sky[ri] if t[0]<a+W_ and t[1]>a)
                        if yy+H_<=y1 and (got is None or (yy+H_-y0)/(y1-y0)<got[0]): got=((yy+H_-y0)/(y1-y0),ri,a,yy,rot,W_,H_)
            if got is None: return None
            _,ri,a,yy,rot,W_,H_=got; new=[]
            for t in sky[ri]:
                if t[1]<=a or t[0]>=a+W_: new.append(t); continue
                if t[0]<a: new.append((t[0],a,t[2]))
                if t[1]>a+W_: new.append((a+W_,t[1],t[2]))
            new.append((a,a+W_,yy+H_)); sky[ri]=sorted(new); res[i]=(a,yy,rot)
        return res
    lo,hi=.4,1.6
    for _ in range(12):
        m=(lo+hi)/2; lo,hi=(m,hi) if pack(m) else (lo,m)
    pl=pack(lo)
    # ---- the new mesh: face first, then the pieces
    VV=[];UU=[];SRC=[];KD=[];FF=[];cnt=0
    def put(uu,loc,px,kd):
        nonlocal cnt
        VV.append(uu);UU.append(px/1024);SRC.append(UV[uu]);KD.extend([kd]*len(uu));FF.append(loc+cnt);cnt+=len(uu)
    f=np.flatnonzero(kind==0); uu,loc=np.unique(F[f],return_inverse=True); loc=loc.reshape(-1,3); p=P0[uu]; q_=np.stack([np.arctan2(p[:,0],p[:,2]+.03)*.128,-p[:,1]],1); mn,mx=q_.min(0),q_.max(0); fs=min(372/(mx-mn)[0],326/(mx-mn)[1]); put(uu,loc,(q_-(mn+mx)/2)*fs+[831,171],0)
    for i,(kd,uu,loc,q_) in enumerate(charts):
        a,yy,rot=pl[i]; q_=q_*lo; q_=q_[:,::-1] if rot else q_; put(uu,loc,q_+[a+2.5,yy+2.5],kd)
    # ---- the locks, over the model's own hair
    at=shell(P0[F[kind==2]]); m0=len(P0); LN=[]; LI=[]
    for k_,L in enumerate(LOCKS):
        v_,f_,n_,u_,i_=lock(at,*L,ink=INK[k_%2]); LI.append(i_); x0,y0,x1,y1=STRIP; half=(x1-x0)/2; u_=u_[:,::1]*[half-6,y1-y0-6]+[x0+3+half*(k_%2),y0+3]; P0=np.vstack([P0,v_]); UV=np.vstack([UV,np.tile([[.5,.5]],(len(v_),1))]); inv=np.concatenate([inv,inv.max()+1+np.arange(len(v_))]); LN.append(n_); put(np.arange(len(P0)-len(v_),len(P0)),f_,u_,2)
    src=np.concatenate(VV); NU=np.concatenate(UU); NS=np.concatenate(SRC); KD=np.array(KD); NF=np.concatenate(FF); Pg=P0[src]; NV=Pg.copy()
    if log: print('faces',len(NF),'face',(kind==0).sum(),'skin',(kind==1).sum(),'hair',(kind==2).sum(),'verts',len(NV),'pieces',len(charts),'hair scale %.2f'%lo,'face px/m %.0f'%fs)
    # some pieces are mirrored on the sheet by the rotation: keep the winding of the body, the uv may flip freely
    NV=(NV-[0,1.2,-.01])*scale+[0,1.2,-.01]
    ni=inv[src]; ni=np.unique(ni,return_inverse=True)[1]; N0=vn(NV,NF,ni)
    # ---- light: hair leans to a round head, the face is one plane
    N=N0.copy(); c0=np.array([0,.93,-.01]); d=(NV-c0)*[1,.85,1]; d/=np.linalg.norm(d,axis=1,keepdims=True); q=KD==2; N[q]=N0[q]*.45+d[q]*.55
    q=KD==0; f_=np.stack([NV[:,0]*2.6,np.full(len(NV),.055),np.full(len(NV),.30)],1); f_/=np.linalg.norm(f_,axis=1,keepdims=True); k=(ss_(.20,.12,np.abs(NV[:,0]))*(1-.5*np.exp(-(Pg[:,0]/.024)**2)*ss_(.804,.826,Pg[:,1])*ss_(.872,.850,Pg[:,1])))[:,None]; N[q]=(N0*(1-.92*k)+f_*.92*k)[q]
    lk=src>=m0; LN=np.concatenate(LN)[src[lk]-m0]; LN/=np.linalg.norm(LN,axis=1,keepdims=True); N[lk]=LN*.62+d[lk]*.38
    N/=np.linalg.norm(N,axis=1,keepdims=True)
    # ---- ink: pushed the same way at every copy of a point, thinner where two locks meet and at their tips
    O=N0.copy(); mean=np.zeros((ni.max()+1,3)); deg=np.zeros(ni.max()+1); 
    for a_,b2 in((0,1),(1,2),(2,0)):
        np.add.at(mean,ni[NF[:,a_]],NV[NF[:,b2]]); np.add.at(mean,ni[NF[:,b2]],NV[NF[:,a_]]); np.add.at(deg,ni[NF[:,a_]],1); np.add.at(deg,ni[NF[:,b2]],1)
    lapl=(mean/np.maximum(deg,1)[:,None])[ni]-NV; conc=(lapl*N0).sum(1)/.012  # above 0: the point lies in a groove
    q=KD==2; O[q]=N0[q]*.55+d[q]*.45; O/=np.linalg.norm(O,axis=1,keepdims=True)
    ow=1-.75*ss_(.05,.6,conc); inner=ss_(.35,-.1,(N0*d).sum(1)); ow*=1-.85*inner; ow[KD==2]*=LINE["hair"]
    # none on the face itself: its outline comes from the jaw, the ears and, from the side, nose and brow
    X_,Y_,Z_=Pg.T; q=KD==0; eye=ss_(.155,.135,np.abs(X_))*ss_(.835,.850,Y_); edge=np.maximum(ss_(.085,.145,np.abs(X_)),ss_(.806,.766,Y_)); mouth=ss_(.060,.030,np.abs(X_))*ss_(.782,.797,Y_)*ss_(.840,.822,Y_); ow[q]=((.36+.64*edge)*(1-eye)*(1-.8*mouth))[q]; tip=np.exp(-(X_/.020)**2)*ss_(.819,.834,Y_)*ss_(.872,.850,Y_); under=ss_(.062,.040,np.abs(X_))*ss_(.768,.778,Y_)*ss_(.822,.806,Y_); ow=np.where(q,ow*(1-under),ow); ow[q]=np.maximum(ow*(1-ss_(.060,.040,np.abs(X_))*ss_(.796,.806,Y_)*ss_(.905,.890,Y_)),.0*tip)[q]
    q=(KD==1)&(Y_>.84)&(Z_>.02); ow[q]=0
    q=~lk&(np.abs(X_)>.100)&(Z_>.0)&(Y_<.880)&(Y_>.795); ow[q]*=np.where(KD<2,ss_(.070,.045,Z_),.30)[q]  # between his cheek and the side strands
    q=~lk&(np.abs(X_)>.095)&(np.abs(X_)<.158)&(Y_>.822)&(Y_<.895)&(Z_>.075); ow[q]=0
    q=(KD<2)&(Z_>.035); ow[q]*=(1-ss_(.088,.104,np.abs(X_))*ss_(.832,.846,Y_))[q]  # nor at the temple, where the face goes in under the hair
    q=KD<2; ow[q]*=(1-.62*ss_(.850,.815,Y_)*ss_(.0,.03,Z_))[q]  # the drawing's fine line round cheeks and chin
    q=(KD==2)&~lk&(np.abs(X_)<.08)&(Z_>.08)&(Y_>.86)&(Y_<1.03); ow[q]*=.25  # the model's own fringe under the middle locks: no ink of its own showing through
    q=~lk; ow[q]*=1-ss_(.004,.012,laid[src[q]])  # a tuft laid back has no line of its own
    O[lk]=LN; ow[lk]=LINE["lock"]*np.concatenate(LI)[src[lk]-m0]
    # ---- the paint
    tex=paint(hm['img'].copy(),T,NF,NU,NS,KD,Pg,NV,N0,P_['hair_gain'])
    g=Pg[NF]; c_=g.mean(1); fn=np.cross(g[:,1]-g[:,0],g[:,2]-g[:,0]); a_=np.abs(c_[:,0]); fold=~lk[NF].any(1)&(a_>.105)&(a_<.150)&(c_[:,1]>.832)&(c_[:,1]<.900)&(c_[:,2]>.095)&(c_[:,2]<.135)&(fn[:,0]*c_[:,0]+fn[:,2]*c_[:,2]<0)
    NF=NF.copy(); NF[fold]=NF[fold][:,::-1]  # the small fold where cheek meets hair: its faces looked inward, and their backs are drawn as ink
    if log: print('fold faces turned outward',fold.sum())
    NF=outward(NV,NF,log)
    save9(out,hm,NV,N,NU,NF,KD,O,ow,tex,log); return dict(V=NV,F=NF,N=N,UV=NU,img=tex,O=O*ow[:,None])
def gb(A,s):
    r=int(3*s)+1; k=np.exp(-(np.arange(-r,r+1)/s)**2/2); k/=k.sum(); A=np.pad(A,r,mode='edge'); A=np.apply_along_axis(lambda q:np.convolve(q,k,'valid'),0,A); return np.apply_along_axis(lambda q:np.convolve(q,k,'valid'),1,A)
def bil(I,u,v):
    h,w=I.shape[:2]; x=np.clip(u,0,w-1.001); y=np.clip(v,0,h-1.001); a,b=x.astype(int),y.astype(int); fx,fy=(x-a)[:,None],(y-b)[:,None]; J=I if I.ndim==3 else I[...,None]
    return (J[b,a]*(1-fx)+J[b,a+1]*fx)*(1-fy)+(J[b+1,a]*(1-fx)+J[b+1,a+1]*fx)*fy
def gmap(F,U,S,vals):
    """per texel: which face, and the vertex values spread over it"""
    I=np.full((S,S),-1); B=np.zeros((S,S,3)); P=U[F]*S
    for t,p in enumerate(P):
        x0,x1=max(int(p[:,0].min())-1,0),min(int(p[:,0].max())+2,S); y0,y1=max(int(p[:,1].min())-1,0),min(int(p[:,1].max())+2,S); X,Y=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5)
        a=(p[1,0]-p[0,0])*(p[2,1]-p[0,1])-(p[1,1]-p[0,1])*(p[2,0]-p[0,0])
        if abs(a)<1e-9: continue
        b1=((X-p[0,0])*(p[2,1]-p[0,1])-(Y-p[0,1])*(p[2,0]-p[0,0]))/a; b2=((p[1,0]-p[0,0])*(Y-p[0,1])-(p[1,1]-p[0,1])*(X-p[0,0]))/a; b0=1-b1-b2; e=-.35/np.sqrt(abs(a)); m=(b0>=e)&(b1>=e)&(b2>=e); inside=(b0>=0)&(b1>=0)&(b2>=0); m&=(I[y0:y1,x0:x1]<0)|inside
        I[y0:y1,x0:x1][m]=t; B[y0:y1,x0:x1][m]=np.stack([b0[m],b1[m],b2[m]],1)
    return I,B
HAIR=[s2('8c93a4'),s2('d3d7df'),s2('fbfcfe')]
EYE=dict(wide=1.05,tall=.98,up=17.)
EY_=(((315,472),(325,463),(340,451),(355,445),(370,443),(372,433),(392,433),(408,440),(424,454),(427,473),(427,490),(424,505),(418,520),(408,533),(398,539),(380,538),(365,533),(350,525),(338,510),(330,499),(322,483)),-134.,318.,1.25,445.,1.314),(((675,467),(665,460),(650,449),(632,441),(615,438),(612,428),(580,428),(556,438),(540,456),(539,470),(540,486),(546,495),(549,510),(556,523),(568,532),(585,537),(605,537),(620,533),(638,526),(646,513),(652,502),(660,488),(669,474)),46.,545.,1.443,440.,1.357)
def paint(tex,T,F,U,SU,KD,Pg,NV,N0,gain):
    S=1024; I,B=gmap(F,U,S,None); ok=I>=0; f=F[I[ok]]; b=B[ok]; mix=lambda A:(A[f]*b[...,None]).sum(1); pos=mix(Pg)*1000; nr=mix(N0); suv=mix(SU)*1024-.5; kd=KD[f[:,0]]; x,y,z=pos.T
    c=bil(T,suv[:,0],suv[:,1]); lum=c@[.3,.59,.11]; col=c.copy()
    # hair: the model's own strokes, as light and as silver as the drawing
    q=kd==2; med=np.median(lum[q]); t=np.clip(lum[q]/med,.35,1.45); lo,mi,hi=HAIR; a=np.clip((t-.55)/.45,0,1)[:,None]; e=np.clip((t-1.0)/.32,0,1)[:,None]; h=lo*(1-a)+mi*a; h=h*(1-e)+hi*e; g_=lum[q][:,None]; col[q]=h*.80+np.clip((g_+(c[q]-g_)*.35)*(.86/med),0,1)*.20
    tx,ty=np.meshgrid(np.arange(S),np.arange(S)); X,Y=tx[ok],ty[ok]; x0,y0,x1,y1=STRIP; q=(X>=x0)&(X<x1)&(Y>=y0)&(Y<y1); half=(x1-x0)/2; u_=((X[q]-x0)%half)/half; v_=(Y[q]-y0)/(y1-y0); odd=(X[q]-x0)>=half
    s_=.5+.5*np.sin(u_*(19+7*odd)+1.3*odd+2.2*v_); t=.93+.13*ss_(.10,.30,v_)*ss_(.72,.40,v_)*(.45+.55*s_)-.05*ss_(.74,1.,v_)-.10*ss_(.10,.0,np.minimum(u_,1-u_)); a=np.clip((t-.55)/.45,0,1)[:,None]; e=np.clip((t-1.0)/.10,0,1)[:,None]; h=lo*(1-a)+mi*a; col[np.flatnonzero(q)]=h*(1-e)+hi*e
    # skin away from the face
    SK=[s2('b9705c'),s2('e8a48a'),s2('fbd0b2'),s2('ffe6cf')]
    ramp=lambda v:(lambda k:np.stack([np.interp(v,[0,.33,.7,1.],[s[i] for s in SK]) for i in range(3)],1))(0)
    q=kd==1; ms=np.median(lum[q]); v=.76+(lum[q]/ms-1)*np.where(z[q]>25,.12,.9); col[q]=ramp(np.clip(v,.3,.95)); neck=(y<752)&q; col[neck]=ramp(np.clip(.42-.10*ss_(752,715,y[neck]),0,1))
    # the face, clean: tone, blush, nose, mouth, brows; the eyes are the drawing's own
    q=kd==0; X,Y,Z=x[q],y[q],z[q]; A=ramp(.80-.12*ss_(802,766,Y)-.12*ss_(112,158,np.abs(X))); 
    def over(A,c_,a): a=np.clip(a,0,1)[:,None]; return A*(1-a)+np.asarray(c_)*a
    A=over(A,s2('eab09a'),.60*shadow(Pg,F,KD,NV,X,Y,Z,nr[q])*ss_(868,900,Y))
    g2=lambda cx,cy,rx,ry:np.exp(-(((np.abs(X)-cx)/rx)**2+((Y-cy)/ry)**2)); A=over(A,s2('f58f76'),.44*g2(92,844,31,16)); A=over(A,s2('fff3e6'),.40*np.exp(-(((np.abs(X)-105)/6.5)**2+((Y-852)/3.2)**2)))
    A=over(A,s2('a5503f'),.85*np.exp(-(((X-3.2-(845-Y)*.25)/1.7)**2+((Y-841)/4.0)**2)**1.3)); A=over(A,s2('fff3e6'),.85*np.exp(-(((X+1.6)/3.0)**2+((Y-852)/6.0)**2)))
    u=np.abs(X+.6)/27.; my=812.3+2.3*u**2.2+.45*np.sign(X)*u  # flatter than on the drawing: seen from the game's height the face's own curve adds the rest
    end=np.clip(u,0,1); dy=np.hypot(Y-my,np.maximum(np.abs(X+.6)-26.5,0)); W=.75+1.15*ss_(.30,.92,u)
    A=over(A,s2('fff0dc'),.38*np.exp(-((Y-my+4.2)/2.3)**2-(X/13)**2)); A=over(A,s2('d98f74'),.42*np.exp(-((Y-my+10.5)/2.6)**2-(X/9.5)**2)); A=over(A,s2('dd9477'),.30*np.exp(-((np.abs(X+.6)-28)/3.2)**2-((Y-my-.5)/3.4)**2))
    A=over(A,s2('6b2f2b'),(1-ss_(W-.55,W+.65,dy))*(.30+.70*ss_(.12,.62,u)))
    for sgn in(1,-1):
        x_=X*sgn; t_=np.clip((x_-42)/80,0,1); yb=961+15*np.sin(np.pi*np.clip(t_*.62,0,1))-3*t_; hw=5.2*(1-.70*t_)*ss_(-3,5,x_-42); D=np.abs(Y-yb); in_=(x_>39)*(x_<123); A=over(A,s2('544c60'),(1-ss_(hw+.7,hw+2.0,D))*in_); A=over(A,s2('c3c8d6'),(1-ss_(hw-1.7,hw-.5,D))*in_)
        t_=np.clip((x_-62)/52,0,1); yl=948+5.5*np.sin(np.pi*t_); A=over(A,s2('c98a72'),.55*(1-ss_(.6,2.2,np.abs(Y-yl)))*ss_(60,68,x_)*ss_(116,104,x_))  # the fold of the lid
    DR=np.asarray(Image.open(R+'Deliverables/neon/45-hero-reimagine/directions/dir_a_face.png').convert('RGB'))/255.
    for poly,x0,p0,kx,q0,ky in EY_:
        M=Image.new('L',(4096,4096)); ImageDraw.Draw(M).polygon([(a*4,b_*4) for a,b_ in poly],fill=255); M=np.asarray(M.resize((1024,1024),Image.BOX).filter(ImageFilter.GaussianBlur(1.0)))/255.
        cx=x0+(np.mean([min(a for a,_ in poly),max(a for a,_ in poly)])-p0)/kx; cy=920-(486-q0)/ky; px=((X-cx)/EYE['wide']+cx-x0)*kx+p0; py=(920-((Y-cy-EYE['up'])/EYE['tall']+cy))*ky+q0; g=(px>300)&(px<690)&(py>420)&(py<550); a=np.zeros(len(X)); a[g]=ss_(.25,.85,bil(M,px[g],py[g])[:,0]); C=np.zeros((len(X),3)); C[g]=bil(DR,px[g],py[g]); hot=ss_(.25,.5,C[:,0]-C[:,2])*ss_(.35,.6,C[:,0]); g_=C@[.3,.59,.11]; C=np.where(hot[:,None]>0,C+(np.clip(g_[:,None]+(C-g_[:,None])*1.12,0,1)**.80-C)*hot[:,None],C); white=ss_(.55,.75,C.min(1)); C=C+(1-C)*.65*white[:,None]; C=np.clip((C-.5)*1.06+.52,0,1); A=over(A,C,a)
        ix=((390 if x0<0 else 597)-p0)/kx+x0; ix=(ix-cx)*EYE['wide']+cx
        for hx,hy,hr,ha in((-16.5,8.,7.8,1.),(11.,-15.,3.6,.7)): A=over(A,s2('ffffff'),ha*(1-ss_(hr-1.3,hr+.4,np.hypot(X-ix-hx,(Y-cy-EYE['up']-hy)*.92))))
    col[q]=A
    head=np.zeros((S,S),bool); 
    for x0,y0,x1,y1 in[(3,773,1021,1021),(640,658,1021,769),(232,626,334,766),(102,48,200,168),(434,48,530,168),(642,2,1022,336)]: head[y0:y1,x0:x1]=True
    out=tex.copy(); out[ok]=col; fill=ok.copy()
    for _ in range(40):  # colours run on into the gutters
        if fill[head].all(): break
        w=np.zeros((S,S)); a=np.zeros((S,S,3))
        for dy,dx in((0,1),(1,0),(0,-1),(-1,0)): r=np.roll(np.roll(fill&head,dy,0),dx,1); w+=r; a+=np.roll(np.roll(out*(fill&head)[...,None],dy,0),dx,1)
        n=(w>0)&~fill&head; out[n]=a[n]/w[n][:,None]; fill|=n
    return out
def shadow(Pg,F,KD,NV,X,Y,Z,n):
    """the fringe's shadow on the brow: which points of the face look up into a lock"""
    hs=(KD[F[:,0]]==2)&(Pg[F][:,:,2].max(1)>.05)&(Pg[F][:,:,1].min(1)<1.02); A=Pg[F[hs]]; d=np.array([-.22,.62,.75]); d/=np.linalg.norm(d); a=np.cross(d,[0,1,0]); a/=np.linalg.norm(a); b=np.cross(d,a); W=420; sc=W/.42; Q=np.stack([A@a,A@b],2); o=np.array([(-.21),(np.median(A@b)-.21)]); q=(Q-o)*sc; D=np.full((W,W),-9.); 
    for t,p in enumerate(q):
        x0,x1=max(int(p[:,0].min()),0),min(int(p[:,0].max())+2,W); y0,y1=max(int(p[:,1].min()),0),min(int(p[:,1].max())+2,W); ar=(p[1,0]-p[0,0])*(p[2,1]-p[0,1])-(p[1,1]-p[0,1])*(p[2,0]-p[0,0])
        if x0>=x1 or y0>=y1 or abs(ar)<1e-9: continue
        xx,yy=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5); b1=((xx-p[0,0])*(p[2,1]-p[0,1])-(yy-p[0,1])*(p[2,0]-p[0,0]))/ar; b2=((p[1,0]-p[0,0])*(yy-p[0,1])-(p[1,1]-p[0,1])*(xx-p[0,0]))/ar; b0=1-b1-b2; m=(b0>=0)&(b1>=0)&(b2>=0); z=(A[t]@d); zz=b0*z[0]+b1*z[1]+b2*z[2]; s=D[y0:y1,x0:x1]; m&=zz>s; s[m]=zz[m]
    p=np.stack([X,Y,Z],1)/1000; u=(p@a-o[0])*sc; v=(p@b-o[1])*sc; k=(np.clip(u,0,W-1).astype(int),np.clip(v,0,W-1).astype(int)); h=(D[k[1],k[0]]>p@d+.002).astype(float)
    M=np.zeros((W,W)); im=None; cnt=np.zeros((W,W)); np.add.at(M,(k[1],k[0]),h); np.add.at(cnt,(k[1],k[0]),1); bl=lambda A_:gb(A_,2.2); M=bl(M)/np.maximum(bl(cnt),1e-6); return ss_(.35,.65,M[k[1],k[0]])
def save9(out,hm,NV,N,NU,NF,KD,O,ow,tex,log):
    g,b=load(H); names=[g['nodes'][i]['name'] for i in g['skins'][0]['joints']]; hd=names.index('Head'); J,W=hm['JOINTS_0'],hm['WEIGHTS_0']; bf=((J[hm['F']]==hd)*W[hm['F']]).sum(2).mean(1)<=.9; Fb=hm['F'][bf]; u,loc=np.unique(Fb,return_inverse=True); loc=loc.reshape(-1,3); nb=len(u)
    cat=lambda a,c:np.concatenate([a,c]); A={'POSITION':cat(hm['POSITION'][u],NV).astype('<f4'),'NORMAL':cat(hm['NORMAL'][u],N).astype('<f4'),'TEXCOORD_0':cat(hm['TEXCOORD_0'][u],NU).astype('<f4'),'JOINTS_0':cat(J[u],np.tile([hd,0,0,0],(len(NV),1))).astype('u1'),'WEIGHTS_0':cat(W[u],np.tile([1,0,0,0],(len(NV),1))).astype('<f4'),
       'TEXCOORD_1':cat(hm['TEXCOORD_1'][u],np.stack([KD<2,KD==2],1)).astype('<f4'),'COLOR_0':np.concatenate([np.full((nb,4),255),np.c_[(O/np.maximum(np.linalg.norm(O,axis=1,keepdims=True),1e-9)*.5+.5)*255,np.clip(ow,0,1)*255]]).round().clip(0,255).astype('u1')}
    idx=cat(loc,NF+nb).astype('<u2'); im=Image.fromarray((tex*255+.5).clip(0,255).astype('u1')); bio=io.BytesIO(); im.save(bio,'PNG',optimize=True); np.savez(out+'.npz',**A,F=idx); im.save(out+'.png')
    # the clips and the skeleton keep their bytes: new buffers go behind them
    pr=g['meshes'][0]['primitives'][0]; body=b[:g['buffers'][0]['byteLength']]
    def add(d,ct,ty,n,tgt,**k):
        nonlocal body
        body+=b'\0'*(-len(body)%4); g['bufferViews'].append(dict(buffer=0,byteOffset=len(body),byteLength=len(d),**({'target':tgt} if tgt else {}))); body+=d
        if ct: g['accessors'].append(dict(bufferView=len(g['bufferViews'])-1,componentType=ct,count=n,type=ty,**k)); return len(g['accessors'])-1
        return len(g['bufferViews'])-1
    n=len(A['POSITION'])
    for k,ct,ty in(('POSITION',5126,'VEC3'),('NORMAL',5126,'VEC3'),('TEXCOORD_0',5126,'VEC2'),('JOINTS_0',5121,'VEC4'),('WEIGHTS_0',5126,'VEC4'),('TEXCOORD_1',5126,'VEC2'),('COLOR_0',5121,'VEC4')):
        x={'min':[float(v) for v in A[k].min(0)],'max':[float(v) for v in A[k].max(0)]} if k=='POSITION' else {'normalized':True} if k=='COLOR_0' else {}; pr['attributes'][k]=add(A[k].tobytes(),ct,ty,n,34962,**x)
    pr['indices']=add(idx.tobytes(),5123,'SCALAR',idx.size,34963); g['images'][0]['bufferView']=add(bio.getvalue(),0,'',0,0); g['buffers'][0]['byteLength']=len(body); js=json.dumps(g,separators=(',',':')).encode(); js+=b' '*(-len(js)%4); body+=b'\0'*(-len(body)%4); g['buffers'][0]['byteLength']=len(body)
    open(out+'.glb','wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(body))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(body),0x004E4942)+body)
    if log: print('whole hero: triangles',len(idx),'verts',n,'glb',len(js)+len(body))
def whole(out):
    d=np.load(out+'.npz'); c=d['COLOR_0'].astype(float); n=d['NORMAL'].astype(float); white=c[:,:3].sum(1)>764; o=np.where(white[:,None],n,c[:,:3]/255*2-1); o/=np.linalg.norm(o,axis=1,keepdims=True); return dict(V=d['POSITION'].astype(float),F=d['F'].astype(int),N=n,UV=d['TEXCOORD_0'].astype(float),img=np.asarray(Image.open(out+'.png'))/255.,mark=d['TEXCOORD_1'].astype(float),O=o*(c[:,3:]/255))
if __name__=='__main__':
    v=sys.argv[1]; build(v); p=[whole(v)]
    big=[draw(p,a,e,W=640,**k) for a,e,k in((0,0,{}),(35,5,{}),(90,0,{}))]; small=[draw(p,a,e,W=640,**k) for a,e,k in((30,30,{}),(200,12,{}),(0,0,dict(center=(0,.875,0),size=.30,outline=0,flat=True)))]
    save([big,small],v+'_look.png')
