from lib import *
g=Glb('guide.glb').mesh(); T=Glb('guide.glb').image(); V=g['POSITION'].astype(float); F=g['F']; UV=g['TEXCOORD_0']
bc=np.array([[1,1,1],[4,1,1],[1,4,1],[1,1,4]])/np.array([[3],[6],[6],[6]])
col=np.zeros((len(F),3))
for b in bc:
    uv=(UV[F]*b[None,:,None]).sum(1); col+=T[np.clip((uv[:,1]*1024).astype(int),0,1023),np.clip((uv[:,0]*1024).astype(int),0,1023)]/4
r,gg,b=col.T; c=V[F].mean(1)
lab=np.full(len(F),'?',dtype='<U6')
red=(r>gg*2.0)&(r>b*1.9)&(r>.35)&(c[:,1]>.40)&(np.abs(c[:,0])<.17)
hair=(b>r*1.0)&(b>.38)&(c[:,1]>.70)
skin=(r>.6)&(r>b*1.25)&(gg>.4)&(~red)&(c[:,1]>.70)
lab[c[:,1]>.70]='head'; lab[red]='scarf'; lab[(lab=='head')&hair]='hair'; lab[(lab=='head')&skin]='skin'
print({k:int((lab==k).sum()) for k in np.unique(lab)}); 
np.savez('glab.npz',lab=lab,col=col)
