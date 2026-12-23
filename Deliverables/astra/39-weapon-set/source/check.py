from pathlib import Path
import json, struct, hashlib, math, io,csv
from PIL import Image
import numpy as np
root=Path(__file__).resolve().parents[1]
models=root/'models'
pairs=root/'pairs';pairs.mkdir(exist_ok=True)
def parse(f):
 raw=f.read_bytes()
 magic,v,length,sz,kind=struct.unpack_from("<4sIII4s",raw)
 assert (magic,v,length,kind)==(b'glTF',2,len(raw),b'JSON')
 j=json.loads(raw[20:20+sz]);data=raw[28+sz:]
 assert len(data)-3<=j['buffers'][0]['byteLength']<=len(data)
 def read(i):
  b=j['bufferViews'][i];return data[b['byteOffset']:b['byteOffset']+b['byteLength']]
 a=[read(i) for i in range(5)]
 return j,a
def arr(f):
 j,a=parse(f);t=j['accessors']
 p,n,u,ids=[np.frombuffer(b,ty) for b,ty in zip(a[:4],['<3f','<3f','<2f','<u2'])]
 assert len(p)==len(n)==len(u)==t[0]['count'] and ids.max()<len(p)
 assert np.isfinite(p).all() and np.allclose(np.linalg.norm(n,axis=1),1,atol=1e-4)
 assert u.max()<1 and u.min()>0
 assert len(j['materials'])==len(j['textures'])==len(j['images'])==len(j['meshes'])==len(j['nodes'])==1
 assert len(j['meshes'][0]['primitives'])==1
 img=Image.open(io.BytesIO(a[4]));assert img.size==(512,512) and img.format=='PNG';img.verify()
 tri=ids.reshape((-1,3));xyz=p[tri];area=np.cross(xyz[:,1]-xyz[:,0],xyz[:,2]-xyz[:,0])
 assert (np.linalg.norm(area,axis=1)>1e-11).all(), f
 assert (np.sum(area*n[tri[:,0]],axis=1)>0).all(),f
 assert len(p)<=3000 and len(tri)<=2500 and f.stat().st_size<1000000
 return j,a,p,n,u,ids
def chunk(k,b,c):
 b+=c*((-len(b))%4);return struct.pack('<I4s',len(b),k)+b
def join(first,second):
 # Compact two-blade inspection GLB. Both blades use the same paint palette.
 group=[arr(models/(name+'_dual.glb')) for name in [first,second]]
 xyz=[];norm=[];uv=[];inds=[];offset=0
 for side,(_,_,p,n,u,ix) in zip([1,-1],group):
  angle=side*.23;c,s=math.cos(angle),math.sin(angle)
  b=np.array([[c,-s,0],[s,c,0],[0,0,1]],np.float32)
  xyz.append(p@b.T+np.array([-.097*side,-.44,0],np.float32));norm.append(n@b.T);uv.append(u)
  inds.append(ix+offset);offset+=len(p)
 j,src=group[0][:2]
 name=first+'_pair'
 j['meshes'][0]['name']=name;j['nodes'][0]['name']=name
 data=bytearray()
 for i,b in enumerate([xyz,norm,uv,inds,None]):
  if b is not None:
   a=np.concatenate(b);buf=a.tobytes()
   j['accessors'][i]['count']=len(a)
   if i==0:j['accessors'][i].update(min=a.min(0).tolist(),max=a.max(0).tolist())
  else:buf=src[4]
  while len(data)%4:data.append(0)
  j['bufferViews'][i].update(byteOffset=len(data),byteLength=len(buf))
  data.extend(buf)
 j['buffers'][0]['byteLength']=len(data)
 chunks=chunk(b'JSON',json.dumps(j,separators=(',',':')).encode(),b' ')+chunk(b'BIN\0',bytes(data),b'\0')
 f=pairs/(name+'.glb');f.write_bytes(struct.pack('<4sII',b'glTF',2,len(chunks)+12)+chunks)
 arr(f)
rows=[]
for f in sorted(models.glob("*.glb")):
 j,a,p,n,u,ids=arr(f)
 mn=p.min(0);mx=p.max(0)
 if f.stem.startswith('k'):
  assert np.allclose([mn[0],mx[0],mn[2],mx[2]],[-.5,.5,-.03,.174503])
  assert mx[1]==-mn[1]
 else:
  end=[-.33,.67] if f.stem.startswith('p') else [.066984 if '_dual' in f.stem else -.17,.83]
  assert np.allclose([mn[1],mx[1]],end,atol=1e-6)
  if f.stem.endswith('_dual'):
   assert parse(models/(f.stem[:-5]+'.glb'))[1][4]==a[4]
 assert (root/'stage/assets/props'/f.stem/f.name).read_bytes()==f.read_bytes()
 rows.append((f.stem,len(ids)//3,len(p),f.stat().st_size,hashlib.sha256(f.read_bytes()).hexdigest()))
assert len(rows)==20
with open(root/'qa/metrics.csv','w',newline='') as out:
 w=csv.writer(out);w.writerow(['file','tris','vertices','bytes','sha256']);w.writerows(rows)
for f in sorted(models.glob('s*_dual.glb')):
 name=f.stem[:-5]
 if name!='s5_gale':join(name,name if name!='s5_cinder' else 's5_gale')
assert len(list(pairs.glob('*.glb')))==5
print('PASS 20 holder models, 5 paired displays, dimensions, winding, textures and exact stage copies')

