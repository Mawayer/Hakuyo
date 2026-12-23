from lib import *
S=2048; Q=np.load('maps.npz'); m=np.load('mesh.npz'); V,UV,F,P=m['V'].astype(float),m['UV'].astype(float),m['F'],m['part']; ok=Q['ok']; names=sorted(set(P)); code=np.zeros(ok.shape,'u1')
for i,n in enumerate(names): code[Q['part']==n]=i
f=F[~(np.isin(P[F[:,0]],['sleeve','leg','boot','hand','thumb'])&(V[F].mean(1)[:,0]<0))]; ib=np.full((S,S),-1,np.int64); bc=np.zeros((S,S,3)); rast(np.c_[UV*S,np.zeros(len(UV))],f,S,S,0,np.full((S,S),-1e9),ib,bc); ao=np.load('ao.npy'); A=np.zeros((S,S),'f4'); q=ib>=0; A[q]=(ao[f[ib[q]]]*bc[q]).sum(1)
np.savez('m2.npz',ok=ok,pos=Q['pos'],nrm=Q['nrm'],src=Q['src'],part=code,names=np.array(names),ao=A)
