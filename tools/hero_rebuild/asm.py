from lib import *
from head import edges,adj,lap
h=np.load('head.npz'); b=np.load('body.npz'); V,F,skin=h['V'],h['F'],h['skin']
# the fringe is trimmed a little so the brows and the whole eye show under it
hv=np.setdiff1d(np.unique(F[~skin]),np.unique(F[skin])); ss_=lambda a,b_,t:(lambda q:q*q*(3-2*q))(np.clip((t-a)/(b_-a),0,1)); P=V[hv]; V=V.copy(); V[hv,1]+=.47*np.clip(.970-P[:,1],0,.10)*(.38+.62*ss_(.160,.115,np.abs(P[:,0])))*ss_(.05,.10,P[:,2])
# ---- charts for the head
S_=1024.
c=V[F].mean(1); n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); ar=np.linalg.norm(n,axis=1)/2; n/=np.maximum(2*ar[:,None],1e-12)
az=np.degrees(np.arctan2(c[:,0],c[:,2]+.03)); fa=skin&(np.abs(az)<78)&(c[:,2]>.0)&(n[:,1]>-.80)&(c[:,1]>.735)&(n[:,2]>-.15); fa|=skin&(np.abs(c[:,0])<.125)&(c[:,2]>.05)&(c[:,1]>.755)&(c[:,1]<.90)  # nose and chin undersides stay in the face island
dirs=np.array([[1,0,0],[-1,0,0],[0,1,0],[0,-1,0],[0,0,1],[0,0,-1],[1,.0,1],[-1,0,1],[1,0,-1],[-1,0,-1],[1,1,0],[-1,1,0],[0,1,1],[0,1,-1]],float); dirs/=np.linalg.norm(dirs,axis=1,keepdims=True)
A=adj(F); score=n@dirs.T; key=lambda: np.where(fa,99,score.argmax(1)+20*skin)
k=key()
for _ in range(12):  # calmer borders: a face joins its neighbours' chart when it still faces it well enough
    s=score.copy()
    for a,b_ in ((0,1),(1,0)):
        nb_=A[:,b_]; ok=(k[nb_]!=99)&(skin[nb_]==skin[A[:,a]]); np.add.at(s,(A[ok,a],k[nb_][ok]%20),.55)
    s[score<.38]-=9; k=np.where(fa,99,s.argmax(1)+20*skin)
# connected charts
par=np.arange(len(F))
def find(a):
    while par[a]!=a: par[a]=par[par[a]]; a=par[a]
    return a
for a,b_ in A:
    if k[a]==k[b_]: par[find(a)]=find(b_)
ch=np.array([find(a) for a in range(len(F))])
sz={q:(ch==q).sum() for q in np.unique(ch)}
for _ in range(3):  # crumbs join a neighbour
    for a,b_ in A:
        for x,y in ((a,b_),(b_,a)):
            if sz.get(ch[x],0)<14 and sz.get(ch[y],0)>sz.get(ch[x],0) and k[y]!=99 and skin[x]==skin[y] and score[x,k[y]%20]>.05: ch[x]=ch[y]; k[x]=k[y]
    sz={q:(ch==q).sum() for q in np.unique(ch)}
charts=[]; face=None
for q in np.unique(ch):
    f=np.flatnonzero(ch==q); u,loc=np.unique(F[f],return_inverse=True); loc=loc.reshape(-1,3); P=V[u]
    if k[f[0]]==99:
        a=np.arctan2(P[:,0],P[:,2]+.03); rho=np.hypot(P[:,0],P[:,2]+.03); q_=np.clip((.812-P[:,1])/.022,0,1); uv=np.stack([a*.128,-P[:,1]+.75*q_*np.clip(.185-rho,0,.2)],1); 
        face=face or []; face.append((f,u,loc,uv)); continue
    d=dirs[k[f[0]]%20]; t=np.cross([0,1,0],d) if abs(d[1])<.9 else np.array([1.,0,0]); t/=np.linalg.norm(t); w=np.cross(d,t); uv=np.stack([P@t,-(P@w)],1)
    best=min(range(0,90,6),key=lambda g_:np.prod(np.ptp(uv@np.array([[np.cos(np.radians(g_)),-np.sin(np.radians(g_))],[np.sin(np.radians(g_)),np.cos(np.radians(g_))]]),axis=0)))
    g_=np.radians(best); uv=uv@np.array([[np.cos(g_),-np.sin(g_)],[np.sin(g_),np.cos(g_)]]); uv-=uv.min(0); 
    if uv[:,0].max()<uv[:,1].max(): uv=uv[:,::-1]*[1,1]
    # the inside of the hair and the skin nobody sees get fewer texels
    ctr=c[f].mean(0)-[0,.95,-.01]; out=(n[f]*(c[f]-[0,.95,-.01])).sum(1)@ar[f]/ar[f].sum()/np.linalg.norm(ctr); under=skin[f[0]] and (c[f][:,1].mean()<.80 or n[f][:,1].mean()<-.6)
    charts.append((f,u,loc,uv*(.62 if out<.25 or under else 1.)))
REG=[(4,772,1020,1020),(640,658,1020,768),(232,626,334,766),(102,48,200,168),(434,48,530,168),(642,6,722,134),(948,6,1020,134)]
def pack(sc,pad=5):
    sky=[[(x0,x1,y0)] for x0,y0,x1,y1 in REG]; out={}
    for i in sorted(range(len(charts)),key=lambda i:-charts[i][3][:,1].max()):
        W,H=charts[i][3].max(0)*sc+pad; done=False; best=None
        for ri,(rx0,ry0,rx1,ry1) in enumerate(REG):
            for rot in (0,1):
                w,h_=(W,H) if not rot else (H,W)
                for s in sky[ri]:
                    x=s[0]
                    if x+w>rx1: continue
                    y=max(t[2] for t in sky[ri] if t[0]<x+w and t[1]>x)
                    if y+h_<=ry1 and (best is None or y+h_-ry0+ri*0<best[0]): best=(y+h_-ry0,ri,x,y,w,h_,rot)
        if best is None: return None
        _,ri,x,y,w,h_,rot=best; out[i]=(x,y,rot); new=[]
        for t in sky[ri]:
            if t[1]<=x or t[0]>=x+w: new.append(t); continue
            if t[0]<x: new.append((t[0],x,t[2]))
            if t[1]>x+w: new.append((x+w,t[1],t[2]))
        new.append((x,x+w,y+h_)); sky[ri]=sorted(new)
    return out
lo,hi=200.,1500.
for _ in range(14):
    m=(lo+hi)/2; lo,hi=(m,hi) if pack(m) else (lo,m)
pl=pack(lo); print('charts',len(charts),'face parts',len(face),'hair px/m',lo)
VV=[];UU=[];NN=[];FF=[];PP=[];cnt=0
def put(u,loc,uvpx,sk,name):
    global cnt
    VV.append(V[u]); UU.append(uvpx/S_); NN.append(h['NF'][u] if sk else h['NH'][u]); FF.append(loc+cnt); PP.extend([name]*len(u)); cnt+=len(u)
allf=np.concatenate([p[3] for p in face]); mn,mx=allf.min(0),allf.max(0); fs=min((1018-644)/(mx-mn)[0],(334-8)/(mx-mn)[1]); fl=[(lambda t:(np.sign((t[:,1,0]-t[:,0,0])*(t[:,2,1]-t[:,0,1])-(t[:,1,1]-t[:,0,1])*(t[:,2,0]-t[:,0,0]))))(uv[loc]) for f,u,loc,uv in face]; print('flipped face uvs',[(int((a>0).sum()),int((a<0).sum())) for a in fl]); print('face px/m',fs,'span',mx-mn)
for f,u,loc,uv in face: put(u,loc,(uv-(mn+mx)/2)*fs+[831,171],True,'face')
for i,(f,u,loc,uv) in enumerate(charts):
    x,y,rot=pl[i]; q=uv*lo; q=q[:,::-1] if rot else q; put(u,loc,q+[x+2.5,y+2.5],bool(skin[f[0]]),'skin' if skin[f[0]] else 'hair')
# ---- the body
BV,BU,BF,bp=b['V'].copy(),b['UV'].copy(),b['F'].copy(),b['part']
x_,y_,z_=BV.T.copy(); q_=bp=='cowl'; w_=ss_(-.01,.09,z_)*ss_(.655,.735,y_); BV[q_,1]-=(.019*w_)[q_]; BV[q_,2]+=(.007*w_)[q_]  # the scarf's front rim sits below the jaw: chin and mouth stay free
q_=(bp=='torso')&(y_>.69); k_=ss_(-.02,.05,z_)*ss_(.71,.733,y_); BV[q_,1]-=(.026*ss_(-.02,.06,z_)*ss_(.69,.73,y_)+.030*k_+.022*ss_(0,.06,z_)*ss_(.692,.699,y_)*(1-k_))[q_]; BV[q_,2]-=(.034*k_)[q_]  # and the collar's edge is tucked behind the neck
q_=np.isin(bp,['leg','boot']); c_=.110; in_=np.clip(c_-np.abs(x_),0,1)*.30*ss_(.30,.20,y_); BV[q_,0]+=(np.sign(x_)*in_)[q_]  # daylight between the calves and between the boots
q_=bp=='tail2'; k_=ss_(.66,.50,y_); BV[q_,0]-=(.050*k_)[q_]; BV[q_,1]-=(.22*np.clip(.62-y_,0,1))[q_]; BV[q_,2]-=(.004*k_)[q_]  # the short tail shows as a second ribbon
# the strips that join the haori to its lining get their own narrow edge beside the haori's island
pf=bp[BF]; mix=np.flatnonzero((pf=='torso').any(1)&(pf=='lining').any(1)); new={}; av=[];au=[]; un=np.abs(BU).max()<=2; q1=S_ if un else 1.
for f_ in mix:
    T_=[v for v in BF[f_] if bp[v]=='torso']
    for k_ in range(3):
        v=BF[f_,k_]
        if bp[v]!='lining': continue
        t_=min(T_,key=lambda w:np.linalg.norm(BV[w]-BV[v])); tu=BU[t_]*q1; hem=tu[1]>330; o_=np.array([0,3.]) if hem else np.array([-3. if tu[0]<300 else 3.,0]); key_=(v,t_)
        if key_ not in new: new[key_]=len(BV)+len(av); av.append(BV[v]); au.append((np.array([BU[v][0]*q1,tu[1]]) if hem else tu)/q1+o_/q1)
        BF[f_,k_]=new[key_]
for p_,k0,k1 in(('tail1',[476,528,563.2,566],[476,502,563,566]),('tail2',[570,617.4,649.4,652],[570,594,649,652])): q_=bp==p_; BU[q_,1]=np.interp(BU[q_,1]*q1,k0,k1)/q1  # the face the player sees gets the texels
BV=np.concatenate([BV,av]); BU=np.concatenate([BU,au]); bp=np.concatenate([bp,['lining']*len(av)]); print('hem edge',len(mix),'faces',len(av),'verts')
i,inv=weld(BV); BN=vnormals(BV[i],inv[BF])[inv]
VV.append(BV);UU.append(BU);NN.append(BN);FF.append(BF+cnt);PP.extend(bp); V_=np.concatenate(VV);U_=np.concatenate(UU);N_=np.concatenate(NN);F_=np.concatenate(FF);P_=np.array(PP)
q_=np.isin(P_,['face','skin'])&(V_[:,1]<.756); V_[q_,1]-=.075*ss_(.756,.737,V_[q_,1])  # the neck runs down inside the scarf, so its cut edge never shows
# ---- weights, from the current hero's skin
S=np.load('skel.npz'); names=[str(x) for x in S['names']]; B={x:i for i,x in enumerate(names)}
o=Glb('old.glb').mesh(); OV=o['POSITION'].astype(float); OF=o['F']; OW=np.zeros((len(OV),24)); 
for q in range(4): np.add.at(OW,(np.arange(len(OV)),o['JOINTS_0'][:,q]),o['WEIGHTS_0'][:,q])
arm=[B[s+t] for s in('Left','Right') for t in('Arm','ForeArm','Hand')]; fw=OW[OF].mean(1); fc=OV[OF].mean(1); isarm=fw[:,arm].sum(1)>.5; ishead=(fw[:,[B['Head'],B['neck']]].sum(1)>.5)
grp={'torso':~isarm&~ishead&(fc[:,1]>.32),'sleeve':(isarm|((fw[:,arm].sum(1)>.15)))&~ishead,'leg':(fc[:,1]<.33)&(fc[:,1]>.10)&~isarm,'boot':(fc[:,1]<.125)}
A0=OV[OF[:,0]];E1=OV[OF[:,1]]-A0;E2=OV[OF[:,2]]-A0
W=np.zeros((len(V_),24)); W[np.isin(P_,['face','skin','hair']),B['Head']]=1
def xfer(sel,gk): I,bc,_=closest(V_[sel],A0,E1,E2,grp[gk]); return (OW[OF[I]]*bc[...,None]).sum(1)
for part,gk in (('torso','torso'),('lining','torso'),('belt','torso'),('buckle','torso'),('strap','torso'),('sleeve','sleeve'),('leg','leg'),('boot','boot')):
    s=P_==part; W[s]=xfer(s,gk)
for sd,ot,sg in(('Left','Right',1),('Right','Left',-1)):
    for part in('leg','boot','sleeve'):
        s=(P_==part)&(V_[:,0]*sg>0); 
        for q in names:
            if q.startswith(ot): W[s,B[q]]=0
s=P_=='leg'; W[s]=W[s]*np.isin(names,['Hips','LeftUpLeg','RightUpLeg','LeftLeg','RightLeg','LeftFoot','RightFoot'])
W/=np.maximum(W.sum(1,keepdims=True),1e-9)
i,inv=weld(V_,2e-5); WW=np.zeros((len(i),24)); np.add.at(WW,inv,W); WW/=WW.sum(1,keepdims=True); f=inv[F_]; bod=np.isin(P_[i],['torso','lining','sleeve','leg','boot','belt'])
WW=lap(WW,f,bod*.5,4); W=WW[inv]
# rigid and hand-set zones
for sd,sg in(('Left',1),('Right',-1)):
    m=np.isin(P_,['hand','thumb'])&(V_[:,0]*sg>0); y=(V_[m]@S['ib'][B[sd+'Hand']][:3,:3].T+S['ib'][B[sd+'Hand']][:3,3])[:,1]/100
    t=np.clip((y+.036)/.032,0,1); W[m]=0; W[m,B[sd+'Hand']]=.4+.6*t; W[m,B[sd+'ForeArm']]=.6-.6*t
W[P_=='cowl']=0; W[P_=='cowl',B['Spine']]=1
tors=np.flatnonzero(P_=='torso')
for part in('tail1','tail2','buckle','strap'):
    m=np.flatnonzero(P_==part); d=np.linalg.norm(V_[m][:,None]-V_[tors][None],axis=2); q=np.argsort(d,1)[:,:4]; w=1/np.take_along_axis(d,q,1)**2; w/=w.sum(1,keepdims=True); X=(W[tors[q]]*w[...,None]).sum(1)
    if part in('buckle',): X[:]=X.mean(0)
    if part.startswith('tail'): 
        k_=np.clip((V_[m,1]-.40)/.26,0,1)[:,None]*.5+.4; sp=np.zeros(24); sp[B['Spine']]=.65; sp[B['Spine01']]=.35; X=X*(1-k_)+sp*k_
        for r in range(0,len(m)-1,8): X[r:r+8]=X[r:r+8].mean(0)
    W[m]=X
o4=np.argsort(-W,1)[:,:4]; w4=np.take_along_axis(W,o4,1); w4[w4<.01]=0; w4/=w4.sum(1,keepdims=True); o4[w4==0]=0
q_=np.flatnonzero((P_=='boot')&(V_[:,1]<.013)); d_=V_[q_]-np.where(V_[q_][:,:1]>0,[[.113,0,.030]],[[-.113,0,.030]]); d_[:,1]=0; h_=N_[q_]*[1,0,1]; h_=np.where(np.linalg.norm(h_,axis=1,keepdims=True)<.35,d_,h_); h_/=np.maximum(np.linalg.norm(h_,axis=1,keepdims=True),1e-9); N_[q_]=h_*.45+[0,.9,0]  # the ink line tapers off at the floor instead of leaving fins
q_=np.isin(P_,['face','skin']); N_[q_,0]*=(1-.55*ss_(.02,.11,V_[:,2]))[q_]  # the face shades as one plane, no lit sliver at the temple
q_=P_=='belt'; N_[q_]=N_[q_]*[1,.15,1]
V_[:,1]-=V_[:,1].min(); V_[:,1]*=1.2/V_[:,1].max() if abs(V_[:,1].max()-1.2)<.02 else 1
np.savez('mesh.npz',V=V_.astype('f4'),N=(N_/np.linalg.norm(N_,axis=1,keepdims=True)).astype('f4'),UV=U_.astype('f4'),F=F_,part=P_,J=o4.astype('u1'),W=w4.astype('f4'))
print('verts',len(V_),'tris',len(F_),V_.min(0),V_.max(0))
# uv preview + overlap check
from PIL import ImageDraw
im=Image.new('RGB',(1024,1024),(30,30,34)); d=ImageDraw.Draw(im); rng=np.random.default_rng(1); colr={p:tuple(rng.integers(70,230,3)) for p in np.unique(P_)}
for t in F_: d.polygon([tuple(U_[q]*1024) for q in t],fill=colr[P_[t[0]]],outline=(20,20,20))
im.save('r/uv.png')
