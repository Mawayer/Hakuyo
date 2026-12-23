import json,struct,io,numpy as np
from PIL import Image
import numba as nb
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
class Glb:
    def __init__(s,p):
        d=open(p,'rb').read(); n=struct.unpack('<I',d[12:16])[0]; s.j=json.loads(d[20:20+n]); s.b=d[28+n:]
    def acc(s,i):
        a=s.j['accessors'][i]; v=s.j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); k=NC[a['type']]; t=CT[a['componentType']]
        assert 'byteStride' not in v or v['byteStride']==k*np.dtype(t).itemsize
        r=np.frombuffer(s.b,t,a['count']*k,o); return r.reshape(-1,k) if k>1 else r
    def mesh(s,i=0):
        q=s.j['meshes'][i]['primitives'][0]; r={k:np.array(s.acc(v)) for k,v in q['attributes'].items()}; r['F']=np.array(s.acc(q['indices'])).reshape(-1,3).astype(np.int64); return r
    def image(s,i=0):
        v=s.j['bufferViews'][s.j['images'][i]['bufferView']]; o=v.get('byteOffset',0); return np.asarray(Image.open(io.BytesIO(s.b[o:o+v['byteLength']])).convert('RGB')).astype(np.float32)/255
def srgb2lin(c): return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def lin2srgb(c): c=np.clip(c,0,1); return np.where(c<=.0031308,c*12.92,1.055*c**(1/2.4)-.055)
@nb.njit(cache=True)
def rast(P,F,W,H,cull,zb,ib,bc):
    # P: screen x,y (down), depth (bigger = nearer)
    for f in range(F.shape[0]):
        a,b,c=F[f]; x0,y0,z0=P[a]; x1,y1,z1=P[b]; x2,y2,z2=P[c]
        d=(y1-y2)*(x0-x2)+(x2-x1)*(y0-y2)
        if abs(d)<1e-12: continue
        if cull==1 and d<0: continue
        if cull==-1 and d>0: continue
        xa=max(0,int(np.floor(min(x0,x1,x2)))); xb=min(W-1,int(np.ceil(max(x0,x1,x2)))); ya=max(0,int(np.floor(min(y0,y1,y2)))); yb=min(H-1,int(np.ceil(max(y0,y1,y2))))
        for y in range(ya,yb+1):
            for x in range(xa,xb+1):
                px=x+.5; py=y+.5
                u=((y1-y2)*(px-x2)+(x2-x1)*(py-y2))/d; v=((y2-y0)*(px-x2)+(x0-x2)*(py-y2))/d; w=1-u-v
                if u<0 or v<0 or w<0: continue
                z=u*z0+v*z1+w*z2
                if z>zb[y,x]: zb[y,x]=z; ib[y,x]=f; bc[y,x,0]=u; bc[y,x,1]=v; bc[y,x,2]=w
VIEWS={'front':(0,0),'right':(90,0),'left':(-90,0),'back':(180,0),'q':(35,12),'ql':(-35,12),'iso':(35,35),'isol':(-40,35),'bq':(145,15),'bql':(215,15),'top':(0,80),'low':(20,-30),'tera':(180,18),'terab':(200,18)}
def view(parts,yaw,pitch=0,W=480,H=None,center=(0,.6,0),size=1.34,ss=2,outline=.016,clay=False,sun=(-0.45,.7,.55),bg=(.42,.36,.45),fx=None):
    """parts: list of dict(V,N,UV,F,tex). glTF space: +Y up, faces +Z. yaw>0 looks from his left(+X)."""
    H=H or W; w,h=W*ss,H*ss; ya,pi=np.radians(yaw),np.radians(pitch)
    fw=np.array([np.sin(ya)*np.cos(pi),np.sin(pi),np.cos(ya)*np.cos(pi)]); rt=np.array([np.cos(ya),0,-np.sin(ya)]); up=np.cross(fw,rt)
    k=h/size; R=np.stack([rt,-up,fw]); c=np.array(center,float)
    sun=np.array(sun,float); sun/=np.linalg.norm(sun)
    img=np.empty((h,w,3)); img[:]=bg; zb=np.full((h,w),-1e9)
    def proj(V):
        q=(V-c)@R.T; return np.stack([q[:,0]*k+w/2,q[:,1]*k+h/2,q[:,2]],1)
    for p in parts:
        V=p['V'].astype(float); N=p['N'].astype(float); N=N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9); F=p['F']
        ib=np.full((h,w),-1,np.int64); bc=np.zeros((h,w,3)); rast(proj(V),F,w,h,-1,zb,ib,bc)
        m=ib>=0; f=F[ib[m]]; b=bc[m][...,None]
        n=(N[f]*b).sum(1); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
        if clay or p.get('tex') is None: base=np.full((len(f),3),.78)
        else:
            t=p['tex']; th,tw=t.shape[:2]; uv=(p['UV'][f]*b).sum(1); x=uv[:,0]*tw-.5; y=uv[:,1]*th-.5; xi=np.floor(x).astype(int); yi=np.floor(y).astype(int); fx_=(x-xi)[:,None]; fy=(y-yi)[:,None]
            g=lambda yy,xx:t[np.clip(yy,0,th-1),np.clip(xx,0,tw-1)]
            base=(g(yi,xi)*(1-fx_)+g(yi,xi+1)*fx_)*(1-fy)+(g(yi+1,xi)*(1-fx_)+g(yi+1,xi+1)*fx_)*fy
        ss_=lambda a,b_,v:(lambda q:q*q*(3-2*q))(np.clip((v-a)/(b_-a),0,1))
        nd=n@sun; lit=ss_(.03,.17,nd)[:,None]; hi=ss_(.55,.69,nd)[:,None]
        # Godot's colour uniforms arrive linear
        S=srgb2lin(np.array([1,.93,.82])); D=srgb2lin(np.array([.6,.53,.8])); bl=srgb2lin(base)
        S=np.array([1,.93,.82]) if RAWU else S; D=np.array([.6,.53,.8]) if RAWU else D
        col=bl*(D*(1-lit)+S*lit)+bl*hi*.07
        side=1-np.clip(n@fw,0,1); col+=srgb2lin(np.array([1,.88,.95]))*((side**3*.22)[:,None]*(.35+.65*lit))
        img[m]=lin2srgb(col)
        if outline>0:
            ib=np.full((h,w),-1,np.int64); rast(proj(V+N*outline),F,w,h,1,zb,ib,bc); img[ib>=0]=(.17,.11,.16)
    return np.clip(img.reshape(H,ss,W,ss,3).mean((1,3)),0,1)
RAWU=True
def sheet(rows,out):
    im=np.concatenate([np.concatenate(r,1) for r in rows],0); Image.fromarray((im*255+.5).astype(np.uint8)).save(out)
def vnormals(V,F,key=None):
    n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); r=np.zeros_like(V)
    ang=[]
    for i in range(3):
        a=V[F[:,(i+1)%3]]-V[F[:,i]]; b=V[F[:,(i+2)%3]]-V[F[:,i]]; c=(a*b).sum(1)/np.maximum(np.linalg.norm(a,axis=1)*np.linalg.norm(b,axis=1),1e-12); an=np.arccos(np.clip(c,-1,1))
        nn=n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12); np.add.at(r,F[:,i],nn*an[:,None])
    return r/np.maximum(np.linalg.norm(r,axis=1,keepdims=True),1e-12)
def weld(V,tol=1e-5):
    q=np.round(V/tol).astype(np.int64); _,i,inv=np.unique(q,axis=0,return_index=True,return_inverse=True); return i,inv.ravel()
@nb.njit(cache=True)
def rays(O,D,A,E1,E2,tmin,tmax,last):
    n=O.shape[0]; T=np.full(n,np.nan); I=np.full(n,-1,np.int64); UV=np.zeros((n,2))
    for i in range(n):
        best=-1.0 if last else 1e9
        for f in range(A.shape[0]):
            d=D[i]; e1=E1[f]; e2=E2[f]
            px=d[1]*e2[2]-d[2]*e2[1]; py=d[2]*e2[0]-d[0]*e2[2]; pz=d[0]*e2[1]-d[1]*e2[0]
            det=e1[0]*px+e1[1]*py+e1[2]*pz
            if abs(det)<1e-14: continue
            s0=O[i,0]-A[f,0]; s1=O[i,1]-A[f,1]; s2=O[i,2]-A[f,2]
            u=(s0*px+s1*py+s2*pz)/det
            if u<-1e-6 or u>1.000001: continue
            qx=s1*e1[2]-s2*e1[1]; qy=s2*e1[0]-s0*e1[2]; qz=s0*e1[1]-s1*e1[0]
            v=(d[0]*qx+d[1]*qy+d[2]*qz)/det
            if v<-1e-6 or u+v>1.000001: continue
            t=(e2[0]*qx+e2[1]*qy+e2[2]*qz)/det
            if t<tmin or t>tmax: continue
            if (last and t>best) or ((not last) and t<best): best=t; T[i]=t; I[i]=f; UV[i,0]=u; UV[i,1]=v
    return T,I,UV
@nb.njit(cache=True)
def closest(P,A,E1,E2,ok):
    # closest point on the mesh (faces with ok[i,group]); ok: bool per face
    n=P.shape[0]; I=np.zeros(n,np.int64); B=np.zeros((n,3)); Q=np.zeros(n)
    for i in range(n):
        bd=1e18
        for f in range(A.shape[0]):
            if not ok[f]: continue
            a=A[f]; e0=E1[f]; e1=E2[f]
            dx=a[0]-P[i,0]; dy=a[1]-P[i,1]; dz=a[2]-P[i,2]
            a00=e0[0]*e0[0]+e0[1]*e0[1]+e0[2]*e0[2]; a01=e0[0]*e1[0]+e0[1]*e1[1]+e0[2]*e1[2]; a11=e1[0]*e1[0]+e1[1]*e1[1]+e1[2]*e1[2]
            b0=e0[0]*dx+e0[1]*dy+e0[2]*dz; b1=e1[0]*dx+e1[1]*dy+e1[2]*dz
            det=a00*a11-a01*a01; s=a01*b1-a11*b0; t=a01*b0-a00*b1
            if s+t<=det:
                if s<0:
                    if t<0 and b0<0: t=0.; s=min(max(-b0/max(a00,1e-18),0.),1.)
                    else: s=0.; t=min(max(-b1/max(a11,1e-18),0.),1.)
                elif t<0: t=0.; s=min(max(-b0/max(a00,1e-18),0.),1.)
                else:
                    iv=1/max(det,1e-20); s*=iv; t*=iv
            else:
                if s<0: s=0.; t=min(max(-b1/max(a11,1e-18),0.),1.)
                elif t<0: t=0.; s=min(max(-b0/max(a00,1e-18),0.),1.)
                else:
                    nu=(a11+b1)-(a01+b0); de=a00-2*a01+a11; s=min(max(nu/max(de,1e-20),0.),1.); t=1-s
            x=dx+s*e0[0]+t*e1[0]; y=dy+s*e0[1]+t*e1[1]; z=dz+s*e0[2]+t*e1[2]; d=x*x+y*y+z*z
            if d<bd: bd=d; I[i]=f; B[i,0]=1-s-t; B[i,1]=s; B[i,2]=t
        Q[i]=np.sqrt(bd)
    return I,B,Q
