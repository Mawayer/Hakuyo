from lib import *; import scipy.sparse as sp, scipy.sparse.csgraph as cg, sys
SPLITS=int(sys.argv[1]) if len(sys.argv)>1 else 330
g=Glb('guide.glb').mesh(); lab=np.load('glab.npz')['lab']; i,inv=weld(g['POSITION']); V=g['POSITION'][i].astype(float); F=inv[g['F']]; c=V[F].mean(1)
lab=np.where((lab=='scarf')&(c[:,1]>.80),'head',lab); keep=(c[:,1]>.70)&(lab!='scarf')&(lab!='?'); F=F[keep]; lab=lab[keep]
def comps(F,n):
    A=sp.coo_matrix((np.ones(len(F)*2),(np.r_[F[:,0],F[:,1]],np.r_[F[:,1],F[:,2]])),shape=(n,n)); return cg.connected_components(A,False)[1]
l=comps(F,len(V)); big=np.bincount(l[F[:,0]]).argmax(); k=l[F[:,0]]==big; F=F[k]; lab=lab[k]
# a few scattered faces were labelled by their paint: eyes, brows and shaded hair. settle them by their neighbours
def edges(F): return np.unique(np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1),axis=0)
def adj(F):
    e=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1); k=e[:,0]*10**6+e[:,1]; o=np.argsort(k,kind='stable'); f=np.tile(np.arange(len(F)),3)[o]; k=k[o]; m=np.flatnonzero(k[1:]==k[:-1]); return np.stack([f[m],f[m+1]],1)
c=V[F].mean(1); skin=lab=='skin'; hair=lab=='hair'
face=(c[:,2]>.05)&(np.abs(c[:,0])<.125)&(c[:,1]<.975)&(lab!='hair'); skin|=face
browish=(lab=='hair')&(np.abs(c[:,0])<.12)&(c[:,2]>.10)&(c[:,1]>.86)&(c[:,1]<.965)
AD=adj(F)
for _ in range(6):
    s=np.zeros(len(F)); d=np.zeros(len(F)); v=np.where(skin,1.,-1.)
    np.add.at(s,AD[:,0],v[AD[:,1]]); np.add.at(s,AD[:,1],v[AD[:,0]]); skin=np.where(s>=2.9,True,np.where(s<=-2.9,False,skin))
for _ in range(2):  # small islands of 'hair' inside the face are the painted brows
    f=F[~skin]; l=comps(f,len(V)); cnt=np.bincount(l[f[:,0]],minlength=l.max()+1); idx=np.flatnonzero(~skin); skin[idx[cnt[l[f[:,0]]]<60]]=True
    f=F[skin]; l=comps(f,len(V)); cnt=np.bincount(l[f[:,0]],minlength=l.max()+1); idx=np.flatnonzero(skin); skin[idx[cnt[l[f[:,0]]]<25]]=False
print('skin',skin.sum(),'hair',(~skin).sum())
def used(V,F): u,f=np.unique(F,return_inverse=True); return V[u],f.reshape(-1,3)
V,F=used(V,F)
def lap(V,F,k,it):
    E=edges(F); n=len(V); deg=np.maximum(np.bincount(E.ravel(),minlength=n),1)[:,None]
    for _ in range(it):
        s=np.zeros_like(V); np.add.at(s,E[:,0],V[E[:,1]]); np.add.at(s,E[:,1],V[E[:,0]]); V=V+k[:,None]*(s/deg-V)
    return V
sv=np.zeros(len(V),bool); sv[F[skin]]=True; hv=np.zeros(len(V),bool); hv[F[~skin]]=True
# the face: flatten the carved eyes and mouth (they are painted), keep the nose, the jaw and the ears
nose=np.exp(-((V[:,0]/.016)**2+((V[:,1]-.838)/.018)**2)); front=np.clip((V[:,2]-.04)/.05,0,1)*np.clip((.125-np.abs(V[:,0]))/.02,0,1)
only=sv&~hv; V0=V.copy(); V=lap(V,F,only*front*(1-.9*nose)*.6,14)
# hair: take the smallest dents out, leave the big overlaps
W=lap(V,F,(hv&~sv)*.5,2); W2=lap(W,F,(hv&~sv)*-.52,2); V=np.where((hv&~sv)[:,None],V*.35+W2*.65,V)
Z=lap(V,F,(hv&~sv)*.5,7); Z=lap(Z,F,(hv&~sv)*-.53,6); dent=np.linalg.norm(Z-V,axis=1); m=np.clip((.0075-dent)/.004,0,1)*(hv&~sv); m=lap(m[:,None]*np.ones(3),F,np.full(len(V),.5),1)[:,0]*(hv&~sv); V=V+(Z-V)*m[:,None]
# longest hair edges get a rounder middle, so the outline of the head is a curve
def split(V,F,skin,n):
    V=list(V); F=[tuple(f) for f in F]; skin=list(skin); N=list(vnormals(np.array(V),np.array(F)))
    import heapq; em={}
    for q,f in enumerate(F):
        for a,b in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0])): em.setdefault((min(a,b),max(a,b)),set()).add(q)
    L=lambda e:-np.linalg.norm(V[e[0]]-V[e[1]])*(1+2.5*(1-N[e[0]]@N[e[1]]))
    hp=[(L(e),e) for e,s in em.items() if len(s)==2 and not any(skin[q] for q in s)]; heapq.heapify(hp); m=0
    while m<n and hp:
        l_,e=heapq.heappop(hp)
        if e not in em or len(em[e])!=2: continue
        a,b=e; pa,pb=V[a],V[b]; na,nb_=N[a],N[b]
        if na@nb_<.35: continue
        mid=(pa+pb)/2; q=mid*.35+.65*((mid-na*((mid-pa)@na))+(mid-nb_*((mid-pb)@nb_)))/2; z=len(V); V.append(q); nn=na+nb_; N.append(nn/np.linalg.norm(nn))
        for f in list(em.pop(e)):
            t=F[f]; o=[x for x in t if x not in e][0]; t1=tuple(z if x==b else x for x in t); t2=tuple(z if x==a else x for x in t); F[f]=t1; F.append(t2); skin.append(skin[f]); g2=len(F)-1
            eb=(min(b,o),max(b,o)); em[eb].discard(f); em[eb].add(g2)
            for ee,s in (((o,z),(f,g2)),((min(a,z),max(a,z)),(f,)),((min(b,z),max(b,z)),(g2,))): em.setdefault(ee,set()).update(s)
        for ee in ((min(a,z),max(a,z)),(min(b,z),max(b,z))): heapq.heappush(hp,(L(ee),ee))
        m+=1
    return np.array(V),np.array(F),np.array(skin)
V,F,skin=split(V,F,skin,SPLITS)
sv=np.zeros(len(V),bool); sv[F[skin]]=True; hv=np.zeros(len(V),bool); hv[F[~skin]]=True
# normals: the light sees a simpler head than the eye does (one clean shadow edge)
N=vnormals(V,F); G=N.copy()
def nsm(N,k,it):
    N=lap(N,F,k,it); return N/np.linalg.norm(N,axis=1,keepdims=True)
C=np.array([0,.95,-.015]); El=(V-C)/np.array([.205,.235,.205])**2; El/=np.linalg.norm(El,axis=1,keepdims=True)
Hn=nsm(N,np.full(len(V),.5),3); Hn=Hn+.55*El*np.clip((Hn*El).sum(1)+.35,0,1)[:,None]; Hn/=np.linalg.norm(Hn,axis=1,keepdims=True)
Cf=np.array([0,.865,-.02]); Ef=(V-Cf)/np.array([.150,.150,.150])**2; Ef[:,1]*=.55; Ef/=np.linalg.norm(Ef,axis=1,keepdims=True)
Fn=nsm(N,np.full(len(V),.5),2); w=(.88*np.clip((V[:,2]-.0)/.05,0,1)*(np.abs(V[:,0])<.15))[:,None]; Fn=Fn*(1-w)+Ef*w; Fn/=np.linalg.norm(Fn,axis=1,keepdims=True)
np.savez('head.npz',V=V,F=F,skin=skin,NH=Hn,NF=Fn,G=G)
print(len(V),len(F))
if __name__=='__main__':
    def parts(o): 
        T=np.zeros((1,2,3)); T[0]=[[.97,.82,.71],[.86,.89,.96]]
        # two shells share the border verts; each keeps its own shading normal
        return [dict(V=V,N=Fn,UV=np.zeros((len(V),2))+[.25,.5],F=F[skin],tex=T),dict(V=V,N=Hn,UV=np.zeros((len(V),2))+[.75,.5],F=F[~skin],tex=T)]
    r=[view(parts(0),y,p,W=440,center=(0,.95,0),size=.56,outline=o,ss=1) for o in(.016,0) for y,p in((0,0),(35,12),(180,15),(90,0))]
    sheet([r[:4],r[4:]],'r/hd.png')
