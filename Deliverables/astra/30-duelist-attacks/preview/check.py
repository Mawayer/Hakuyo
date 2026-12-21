import numpy as np,json,struct
from pathlib import Path
shape=np.fromfile("shape.bin",'<f4').reshape(-1,3)
names=json.loads(Path('bones.json').read_text())
f=open('mesh.bin','rb')
def number():return int.from_bytes(f.read(4),'little')
def load(t):return np.frombuffer(f.read(number()),t)
meshes=[]
while f.tell()<Path('mesh.bin').stat().st_size:
 v=load('f').reshape(-1,3); tri=load('i').reshape(-1,3); ids=load('i').reshape(len(v),-1); w=load('f').reshape(ids.shape)
 b=np.fromfile(f,'i',number())
 meshes.append((v,tri,ids,w,b))
f.close()
poses={}
buf=np.fromfile('poses.bin','f').reshape(-1,21+sum(len(m[-1])*4 for m in meshes),3)
for variant,n,(cnt,sec) in json.loads(Path('plan.json').read_text()):
 poses[variant,n]=buf[:cnt];buf=buf[cnt:]

v,tri,ids,w,b=meshes[0]
assert len(meshes)==1
hand=names.index("RightHand")
fore=names.index("RightForeArm")
valid=~np.any(((w*((b[ids]==hand)|(b[ids]==fore))).sum(1)>.4)[tri],1)
onlyhand=~np.any(((w*(b[ids]==hand)).sum(1)>.4)[tri],1)
body=tri[valid];sleeve=tri[onlyhand]
V=np.zeros((len(v),len(b),4),np.float32)
for j in range(ids.shape[1]):
 V[np.arange(len(v)),ids[:,j]]+=np.column_stack([w[:,j],w[:,j,None]*v])
V=V.reshape(len(v),-1)
def dot(a,b):return np.sum(a*b,-1)
def norm(a):return np.sqrt(dot(a,a))


def edges(a,b):
 # All 3x3 edge distances.
 x=np.repeat(a,3,axis=1);y=np.tile(b,(1,3,1))
 u=np.repeat(np.roll(a,-1,axis=1)-a,3,axis=1)
 e=np.tile(np.roll(b,-1,axis=1)-b,(1,3,1))
 w=x-y
 aa=dot(u,u);bb=dot(u,e);cc=dot(e,e);dd=dot(u,w);ee=dot(e,w)
 st=np.clip((bb*ee-cc*dd)/np.maximum(1e-18,aa*cc-bb*bb),0,1)
 et=np.clip((bb*st+ee)/np.maximum(cc,1e-18),0,1)
 st=np.clip((bb*et-dd)/np.maximum(aa,1e-18),0,1)
 return norm(w+st[:,:,None]*u-et[:,:,None]*e).min(1)
def face(a,b):
 E=np.roll(b,-1,axis=1)-b
 N=np.cross(E[:,0],E[:,1]);L=norm(N)
 N=N/np.maximum(L,1e-12)[:,None]
 def inside(x):
  base=np.ones(x.shape[:2],bool)
  for i in range(3):
   side=np.cross(N,E[:,i])
   base &= dot(side[:,None],x-b[:,i:i+1])>=-1e-9
  return base & (L[:,None]>1e-12)
 da=dot(a-b[:,:1],N[:,None])
 db=np.roll(da,-1,axis=1)
 t=da/np.where(abs(da-db)<1e-14,1,da-db)
 intersection=inside(a+(np.roll(a,-1,axis=1)-a)*t[:,:,None])&(da*db<=0)
 return np.where(intersection,0,np.where(inside(a),abs(da),1e9)).min(1)
def dist(A,B):return np.minimum(edges(A,B),np.minimum(face(A,B),face(B,A)))

sidx=np.fromfile('tri.bin','i').reshape(-1,3)
S=shape[sidx].astype('d')*496
legs=np.any(((w*(b[ids]<9)).sum(1)>.4)[tri],1)
masks=[~np.any(((w*(b[ids]==names.index(side+'Hand'))).sum(1)>.4)[tri],1) for side in ['Right','Left']]

# S in mm, in mounted coordinates
def test(X,idx,keep,blade,cap=6):
 lo=blade.min(1)-cap;hi=blade.max(1)+cap
 for j in range(3):keep &= ~((X[:,j]<lo[:,j].min())[idx].all(1)|(X[:,j]>hi[:,j].max())[idx].all(1))
 I=np.where(keep)[0]
 if not len(I):return cap
 T=X[idx[I]].astype('d')
 q=T.min(1);r=T.max(1)
 test=np.ones((len(T),len(blade)),bool)
 for j in [1,0,2]:test&=(q[:,None,j]<=hi[:,j])&(r[:,None,j]>=lo[:,j])
 i,j=np.where(test)
 gap=cap
 for n in range(0,len(i),2048):
  gap=min(gap,dist(T[i[n:n+2048]],blade[j[n:n+2048]]).min())
  if gap<.001:return 0
 return gap
def mask(side):
 return ~np.any(((w*np.isin(b[ids],[names.index(side+a) for a in ['Hand','ForeArm']])).sum(1)>.4)[tri],1)
nm=[mask('Right'),mask('Left')]
exposed=S[S[:,:,1].max(1)>90.57]
def measure(p,full=False):
 G=V@p[21:]
 r,l=[shape@p[o+4:o+7]+p[o+3] for o in [0,7]]
 out=[]
 for i,o in enumerate([0,7]):
  X=(G-p[o+3])@p[o+4:o+7].T*(1000/.496)
  out.append(test(X,tri,nm[i].copy(),S))
  out.append(test(X,tri,~nm[i],exposed))
  if full:out.append(test(X,tri,masks[i]&~nm[i],S))
 out.append(test((l-p[3])@p[4:7].T*(1000/.496),sidx,np.ones(len(sidx),bool),S))
 out.append(min(r[:,1].min(),l[:,1].min())*1000)
 return out
def report(full=False):
 rows=[]
 for (key,k),a in poses.items():
  M=np.array([measure(p,full) for p in a])
  print(k,np.round(M.min(0),2),*[np.where(m<.1)[0].tolist() if sum(m<.1)<20 else int(sum(m<.1)) for m in M.T],flush=True)
  for j,row in enumerate(M):rows.append(k+','+str(j/2)+','+','.join('%.4f'%x for x in row))
 Path('check.csv').write_text('clip,frame,R_body,R_blade_own_arm,'+('R_fitting,' if full else '')+'L_body,L_blade_own_arm,'+('L_fitting,' if full else '')+'swords,floor\n'+'\n'.join(rows))
report(True)
