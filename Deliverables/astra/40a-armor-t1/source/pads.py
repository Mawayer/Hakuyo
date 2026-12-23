import numpy as np,io,json,struct,shutil
from pathlib import Path
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
MODELS=ROOT/'items'
def atlas(name):
 # Top panel on the left, unrolled gusset on the right
 yy,xx=np.mgrid[0:256,0:256]
 x=(xx-76)/1.85; z=(yy-128)/1.98
 def rgb(c):return np.array(list(bytes.fromhex(c)))
 r=np.maximum.reduce([abs(x)-36,abs(z)-55,(abs(x)+abs(z)-78)*.71])
 o=np.full((256,256,3),rgb('3e2825'),float)
 def paint(m,c):o[m]=rgb(c)
 for k,c in [(-2,'6a3a26'),(-5,'c98a54'),(-8,'774128'),(-10,'975434'),(-15,'a66238')]:
  paint(r<k,c)
 paint((abs(r+11)<1.1)&(np.cos(np.arctan2(z,x)*26)>-.25),'edc48a')
 paint((abs(z)<10)&(r<-5),'452e25')
 paint((abs(z)<7)&(r<-5),'7d462e')
 def stud(distance,shade):
  for sz,c in [(10,'332323'),(8,'52545a'),(6,'8e989e')]:
   paint(distance<sz,c)
  paint((distance<5)&shade,'c2c5bb')
 stud(np.hypot(x,abs(z)-29),x<0)
 stud(np.hypot(x,z)*.77,z<0)
 side=xx>150
 paint(side,'583025')
 for l,h,c in [(0,35,'46312b'),(35,65,'aa693c'),(65,85,'723a29'),(85,95,'351f1d'),(95,162,'945535'),(162,185,'512e25'),(185,220,'68717a'),(220,232,'a8a99d'),(232,256,'332322')]:
  paint(side&(yy>=l)&(yy<h),c)
 paint(side&(abs(yy-114)<4)&(xx%5<3),'deb077')
 stud(np.where(side,np.hypot((xx-167)%21-10, (yy-148)*.22)*1.68,100),yy<146)
 rng=np.random.default_rng(128)
 light=1+.06*np.sin(.11*xx+.025*yy)+.04*np.cos(yy*.15)+rng.normal(0,.033,x.shape)
 o*=light[...,None]
 data=io.BytesIO();Image.fromarray(o.clip(0,255).astype('uint8')).save(data,'PNG');return data.getvalue()
def build(d):
 model='guard_pad_'+('l' if d==1 else 'r')
 pos=[];uv=[];indices=[];nor=[]
 # Curved octagonal face, rolled edge and a recessed saddle tucked into the upper sleeve
 ring=np.array([[-36,-42],[-23,-55],[23,-55],[36,-42],[36,42],[23,55],[-23,55],[-36,42]])
 ring=np.array([p+(q-p)*k/n for p,q,n in zip(ring,np.roll(ring,-1,0),[1,4,1,6,1,4,1,6]) for k in range(n)])
 n=len(ring)
 def xyz(x,z,depth):
  a=x+181
  y=735-.17*(a-142)-.0044*(a-146)**2-.006*z**2
  tuck=np.clip((depth-33)/29,0,1)*np.clip(-x/26,0,1)*32
  return ((a-144-tuck)*d*.001,(y-depth-677)*.001,z*.001)
 def point(x,z,depth,tx=None):
  pos.append(xyz(x,z,depth))
  uv.append(((76+1.85*x)/256,(128+1.98*z)/256) if tx is None else tx)
  return len(pos)-1
 def face(a,b,c):
  indices.extend([a,c,b] if d==1 else [a,b,c])
 top=point(0,0,0)
 prev=None
 for r,h in [(.34,0),(.63,0),(.86,0),(.96,3)]:
  ids=[point(x*r,z*r,h) for x,z in ring]
  for i in range(n):
   j=(i+1)%n
   if prev is None: face(top,ids[i],ids[j])
   else: face(prev[i],ids[i],ids[j]);face(prev[i],ids[j],prev[j])
  prev=ids
 prev=None
 for r,h,l in [(.96,3,10),(1,8,48),(1,22,95),(.98,35,162),(.96,45,180),(.95,55,218),(.88,62,242)]:
  ids=[point(*(ring[i%n]*r),h,((158+i*90/n)/256,l/256)) for i in range(n+1)]
  if prev:
   for i in range(n):
    face(prev[i],ids[i],ids[i+1]);face(prev[i],ids[i+1],prev[i+1])
  prev=ids
 c=point(0,0,62,(.78,.96))
 for i in range(n):face(c,prev[i+1],prev[i])
 from collections import Counter
 edges=Counter();norm={}
 for a,b,c in np.array(indices).reshape(-1,3):
  u,v,w=pos[a],pos[b],pos[c]
  nn=np.cross(np.subtract(v,u),np.subtract(w,u));nn/=np.linalg.norm(nn)
  for p,q in [(u,v),(v,w),(w,u)]:
   norm[p]=norm.get(p,0)+nn;edges[p,q]+=1
 assert all(v==edges[q,p]==1 for (p,q),v in edges.items())
 nor=[(norm[p]/np.linalg.norm(norm[p])).tolist() for p in pos]
 assert len(indices)//3<=550
 blob=bytearray();views=[];acc=[]
 def add(b,target=None):
  while len(blob)%4:blob.append(0)
  rec=dict(buffer=0,byteOffset=len(blob),byteLength=len(b))
  if target:rec['target']=target
  views.append(rec);blob.extend(b);return len(views)-1
 for j,(lst,t) in enumerate([(pos,'VEC3'),(nor,'VEC3'),(uv,'VEC2'),(indices,'SCALAR')]):
  a=np.array(lst,dtype='<u2' if j==3 else '<f4')
  r=dict(bufferView=add(a.tobytes(),34963 if j==3 else 34962),componentType=5123 if j==3 else 5126,count=len(a),type=t)
  if j==0:r.update(min=a.min(0).tolist(),max=a.max(0).tolist())
  acc.append(r)
 tex=add(atlas(model.removesuffix('_dual')))
 doc=dict(asset=dict(version="2.0",generator="Hakuyo / Astra 40a"),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name=model)],
 meshes=[dict(name=model,primitives=[dict(attributes=dict(POSITION=0,NORMAL=1,TEXCOORD_0=2),indices=3,material=0)])],
 materials=[dict(name=model+'_paint',pbrMetallicRoughness=dict(baseColorTexture=dict(index=0),metallicFactor=0,roughnessFactor=.83))],
 textures=[dict(source=0)],images=[dict(name=model+'_albedo',bufferView=tex,mimeType='image/png')],
 buffers=[dict(byteLength=len(blob))],bufferViews=views,accessors=acc)
 def chunk(f,b,fill):
  b+=fill*((-len(b))%4);return struct.pack('<I4s',len(b),f)+b
 chunks=chunk(b'JSON',json.dumps(doc,separators=(',',':')).encode(),b' ')+chunk(b'BIN\0',bytes(blob),b'\0')
 data=struct.pack('<4sII',b'glTF',2,len(chunks)+12)+chunks
 f=MODELS/(model+'.glb');f.write_bytes(data)
 dest=ROOT/'stage/assets/props'/model
 dest.mkdir(parents=True,exist_ok=True)
 shutil.copyfile(f,dest/f.name)
 print(model,len(indices)//3,len(pos),len(data))

for d in [1,-1]:build(d)
