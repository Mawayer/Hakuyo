from lib import *
@nb.njit(cache=True)
def occ(O,D,A,E1,E2,tmin,tmax):
    n=O.shape[0]; T=np.full(n,9.)
    for i in range(n):
        d=D[i]
        for f in range(A.shape[0]):
            e1=E1[f]; e2=E2[f]; s0=O[i,0]-A[f,0]; s1=O[i,1]-A[f,1]; s2=O[i,2]-A[f,2]
            if s0*s0+s1*s1+s2*s2>(tmax+.06)**2: continue
            px=d[1]*e2[2]-d[2]*e2[1]; py=d[2]*e2[0]-d[0]*e2[2]; pz=d[0]*e2[1]-d[1]*e2[0]; det=e1[0]*px+e1[1]*py+e1[2]*pz
            if abs(det)<1e-14: continue
            u=(s0*px+s1*py+s2*pz)/det
            if u<0 or u>1: continue
            qx=s1*e1[2]-s2*e1[1]; qy=s2*e1[0]-s0*e1[2]; qz=s0*e1[1]-s1*e1[0]; v=(d[0]*qx+d[1]*qy+d[2]*qz)/det
            if v<0 or u+v>1: continue
            t=(e2[0]*qx+e2[1]*qy+e2[2]*qz)/det
            if t>tmin and t<T[i]: T[i]=t
            if T[i]<tmax*.3: break
    return T
if __name__=='__main__':
    m=np.load('mesh.npz'); V,F=m['V'].astype(float),m['F']; i,inv=weld(V,2e-5); W=V[i]; f=inv[F]; N=vnormals(W,f); A=W[f[:,0]];E1=W[f[:,1]]-A;E2=W[f[:,2]]-A
    k=np.arange(20)+.5; ph=k*2.39996; z=np.sqrt(1-k/20*.95); H=np.stack([np.sqrt(1-z*z)*np.cos(ph),np.sqrt(1-z*z)*np.sin(ph),z],1); R=.07; ao=np.zeros(len(W))
    t=np.cross(N,np.where(np.abs(N[:,1:2])<.9,[[0,1,0]],[[1,0,0]])); t/=np.linalg.norm(t,axis=1,keepdims=True); b=np.cross(N,t)
    for q in H:
        d=q[0]*t+q[1]*b+q[2]*N; T=occ(W+N*.0025,d,A,E1,E2,.001,R); ao+=np.clip(1-T/R,0,1)
    np.save('ao.npy',np.clip(ao/20,0,1)[inv]); print(np.percentile(ao/20,[5,50,90]))
