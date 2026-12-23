# per texel: position, normal, part; and the sculpt's own paint sampled at the nearest point of the same material
from lib import *; from scipy.spatial import cKDTree
m=np.load('mesh.npz'); V,N,UV,F,P=m['V'].astype(float),m['N'].astype(float),m['UV'].astype(float),m['F'],m['part']; S=2048
mir=np.isin(P[F[:,0]],['sleeve','leg','boot','hand','thumb'])&(V[F].mean(1)[:,0]<0); f=F[~mir]
ib=np.full((S,S),-1,np.int64); bc=np.zeros((S,S,3)); zb=np.full((S,S),-1e9)
rast(np.c_[UV*S,np.zeros(len(UV))],f,S,S,0,zb,ib,bc)
# half a texel of dilation so borders are covered
yy,xx=np.nonzero(ib<0); 
ok=ib>=0; pos=np.zeros((S,S,3)); nrm=np.zeros((S,S,3)); t=f[ib[ok]]; w=bc[ok][...,None]; pos[ok]=(V[t]*w).sum(1); nrm[ok]=(N[t]*w).sum(1); part=np.full((S,S),'',dtype='<U6'); part[ok]=P[t[:,0]]
g=Glb('guide.glb').mesh(); T=Glb('guide.glb').image(); L=np.load('glab.npz'); lab=L['lab'].copy(); GV=g['POSITION'].astype(float); GF=g['F']; c=GV[GF].mean(1); lab[(lab=='scarf')&(c[:,1]>.80)]='head'
A=GV[GF[:,0]];E1=GV[GF[:,1]]-A;E2=GV[GF[:,2]]-A
@nb.njit(cache=True)
def near(P,C,A,E1,E2):
    n=P.shape[0]; I=np.zeros(n,np.int64); B=np.zeros((n,2))
    for i in range(n):
        bd=1e18
        for f in C[i]:
            a=A[f];e0=E1[f];e1=E2[f]; dx=P[i]-a; d00=(e0*e0).sum();d01=(e0*e1).sum();d11=(e1*e1).sum();d20=(dx*e0).sum();d21=(dx*e1).sum(); de=d00*d11-d01*d01
            if de<1e-20: continue
            v=(d11*d20-d01*d21)/de; w=(d00*d21-d01*d20)/de; v=min(max(v,0.),1.); w=min(max(w,0.),1.)
            if v+w>1: s=v+w; v/=s; w/=s
            q=dx-v*e0-w*e1; d=(q*q).sum()
            if d<bd: bd=d;I[i]=f;B[i,0]=v;B[i,1]=w
    return I,B
src=np.zeros((S,S,3)); red=np.isin(part,['cowl','tail1','tail2']); hr=part=='hair'; sk=np.isin(part,['face','skin']); cl=ok&~red&~hr&~sk
gn=np.cross(E1,E2); gn/=np.maximum(np.linalg.norm(gn,axis=1,keepdims=True),1e-12)
for sel,gl in((red,lab=='scarf'),(hr,lab=='hair'),(sk,np.isin(lab,['skin','head'])),(cl,lab=='?')):
    ids=np.flatnonzero(gl); kd=cKDTree(np.c_[c[ids],gn[ids]*.03]); C=ids[kd.query(np.c_[pos[sel],nrm[sel]*.03],k=10)[1]]; I,B=near(pos[sel],C,A,E1,E2)
    uv=g['TEXCOORD_0'][GF[I]]; q=uv[:,0]*(1-B.sum(1))[:,None]+uv[:,1]*B[:,:1]+uv[:,2]*B[:,1:]; x=np.clip(q*1024-.5,0,1022.99); xi=x.astype(int); fr=x-xi; a=lambda j,i_:T[xi[:,1]+j,xi[:,0]+i_]
    src[sel]=(a(0,0)*(1-fr[:,:1])+a(0,1)*fr[:,:1])*(1-fr[:,1:])+(a(1,0)*(1-fr[:,:1])+a(1,1)*fr[:,:1])*fr[:,1:]
np.savez('maps.npz',ok=ok,pos=pos.astype('f4'),nrm=nrm.astype('f4'),part=part,src=src.astype('f4'))
print(ok.mean())
if __name__=='__main__':
    Image.fromarray((src*255).astype('u1')).save('r/src.png')
    q=dict(V=V,N=N,UV=UV,F=F,tex=src)
    sheet([[view([q],y,p,W=480,ss=1) for y,p in((0,0),(35,12),(180,12),(35,35))]],'r/m.png')
