from h import *
HAIR_SHADE,HAIR_SUN=(1.333,1.538,1.0625),(1.,1.083,1.25)  # times shade_color and sun_color, on the hair
SUN=np.array([-.55,1.3,.7]); SUN/=np.linalg.norm(SUN)
def draw(parts,yaw,pitch=0.,center=(0,.93,0),size=.62,W=520,ss=2,outline=.016,persp=0.,sun=None,flat=False,bg=(.42,.44,.52)):
    """parts: dicts V,F,N,UV,img,mark(optional nx2). yaw = where the camera stands, 0 = in front (+z)."""
    n=W*ss; ya,pi=np.radians(yaw),np.radians(pitch); bw=np.array([np.sin(ya)*np.cos(pi),np.sin(pi),np.cos(ya)*np.cos(pi)]); rt=np.array([np.cos(ya),0,-np.sin(ya)]); up=np.cross(bw,rt); s=SUN if sun is None else sun
    Z=np.full((n,n),-1e9); C=np.empty((n,n,3)); C[:]=bg
    def rast(V,F,cull,shade):
        q=V-np.array(center); d=q@bw; k=1. if not persp else persp/(persp-d); x=(q@rt)*k/size*n+n/2; y=n/2-(q@up)*k/size*n
        P=np.stack([x,y,d],1)[F]; ar=(P[:,1,0]-P[:,0,0])*(P[:,2,1]-P[:,0,1])-(P[:,1,1]-P[:,0,1])*(P[:,2,0]-P[:,0,0]); keep=np.flatnonzero((ar<-1e-9) if cull=='back' else (ar>1e-9))
        for t in keep:
            p=P[t]; x0,x1=max(int(p[:,0].min()),0),min(int(p[:,0].max())+2,n); y0,y1=max(int(p[:,1].min()),0),min(int(p[:,1].max())+2,n)
            if x0>=x1 or y0>=y1: continue
            X,Y=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5); a=ar[t]
            b1=((X-p[0,0])*(p[2,1]-p[0,1])-(Y-p[0,1])*(p[2,0]-p[0,0]))/a; b2=((p[1,0]-p[0,0])*(Y-p[0,1])-(p[1,1]-p[0,1])*(X-p[0,0]))/a; b0=1-b1-b2
            z=b0*p[0,2]+b1*p[1,2]+b2*p[2,2]; m=(b0>=-1e-6)&(b1>=-1e-6)&(b2>=-1e-6)&(z>Z[y0:y1,x0:x1])
            if m.any(): Z[y0:y1,x0:x1][m]=z[m]; C[y0:y1,x0:x1][m]=shade(t,np.stack([b0[m],b1[m],b2[m]],1))
    for p in parts:
        V,F,N,UV,I=p['V'],p['F'],p['N'],p['UV'],p['img']; S=np.array(I.shape[1::-1]); mk=p.get('mark')
        def sh(t,b,V=V,F=F,N=N,UV=UV,I=I,S=S,mk=mk):
            f=F[t]; uv=b@UV[f]*S-.5; x=np.clip(uv[:,0],0,S[0]-1.001); y=np.clip(uv[:,1],0,S[1]-1.001); xi,yi=x.astype(int),y.astype(int); fx,fy=(x-xi)[:,None],(y-yi)[:,None]
            c=(I[yi,xi]*(1-fx)+I[yi,xi+1]*fx)*(1-fy)+(I[yi+1,xi]*(1-fx)+I[yi+1,xi+1]*fx)*fy
            if flat: return c
            nn=b@N[f]; nn/=np.maximum(np.linalg.norm(nn,axis=1,keepdims=True),1e-9); l=nn@s; ss_=lambda a,b_,v:(lambda q:q*q*(3-2*q))(np.clip((v-a)/(b_-a),0,1)); lit=ss_(.03,.17,l)[:,None]; hi=ss_(.55,.69,l)[:,None]
            D=np.array([.6,.53,.8])*np.ones((len(c),3))
            if mk is not None: m_=b@mk[f]; D=D*(1+(np.array([1.52,1.48,.98])-1)*m_[:,:1]+(np.array(HAIR_SHADE)-1)*m_[:,1:])
            D=D if mk is None else (lambda k_:D*(1-k_)+np.array([.95,.94,.97])*k_)((ss_(.84,.95,c.min(1))*(b@mk[f])[:,0])[:,None]); L_=np.array([1,.9,.76])*(1+((np.array(HAIR_SUN)-1)*(b@mk[f][:,1:]))) if mk is not None else np.array([1,.9,.76]); o=c*(D*(1-lit)+L_*lit)+c*hi*.07; side=1-np.clip(nn@bw,0,1); return o+np.array([1,.88,.95])*(side**3*.22)[:,None]*(.35+.65*lit)*(1 if mk is None else 1-.7*(b@mk[f][:,:1]))
        rast(V,F,'back',sh)
    if outline:
        for p in parts: rast(p['V']+p.get('O',p['N'])*outline,p['F'],'front',lambda t,b:np.array([.17,.11,.16]))
    return np.clip(C.reshape(W,ss,W,ss,3).mean((1,3)),0,1)
def save(rows,p): Image.fromarray((np.concatenate([np.concatenate(r,1) for r in rows],0)*255+.5).astype('u1')).save(p)
def part(m,sel=None,mark=None):
    F=m['F'] if sel is None else m['F'][sel]; return dict(V=m['POSITION'].astype(float),F=F,N=m['NORMAL'].astype(float),UV=m['TEXCOORD_0'].astype(float),img=m['img'],mark=mark if mark is not None else (m['TEXCOORD_1'].astype(float) if 'TEXCOORD_1' in m else None))
if __name__=='__main__':
    import time; t=time.time(); g=mesh(G); h=mesh(H); r_,gg,b=facecol(g).T; mk=np.zeros((len(g['POSITION']),2)); y=g['POSITION'][g['F']][:,:,1].mean(1)
    for sel,k in(((y>.70)&(r_>b*1.12)&(gg>.4),0),((y>.70)&(b>r_),1)): mk[g['F'][sel].ravel(),k]=1
    P=[part(g,mark=mk)]; Q=[part(h)]
    save([[draw(p,a,e) for a,e in((0,0),(35,5),(90,0),(30,30))] for p in(P,Q)],'look1.png'); print(time.time()-t)
