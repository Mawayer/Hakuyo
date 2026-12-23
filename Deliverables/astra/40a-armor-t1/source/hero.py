from pathlib import Path
import numpy as np,struct,json
from PIL import Image
base=Path(__file__).resolve().parents[1]
src=base/'stage/assets/characters/hero'
f=(src/'hero.glb').read_bytes()
n=struct.unpack_from('<I',f,12)[0]
g=json.loads(f[20:20+n])
buf=f[28+n:]
def acc(i):
 a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]
 return np.frombuffer(buf,dtype={5121:'u1',5123:'u2',5125:'u4',5126:'f4'}[a['componentType']],offset=v.get('byteOffset',0)+a.get('byteOffset',0),count=a['count']*{'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]).reshape(a['count'],-1)
p=g['meshes'][0]['primitives'][0]
pos,uv,j,w=[acc(p['attributes'][a]) for a in ['POSITION','TEXCOORD_0','JOINTS_0','WEIGHTS_0']]
tri=acc(p['indices']).reshape(-1,3)
joints=[g['nodes'][i]['name'] for i in g['skins'][0]['joints']]
bind=np.linalg.inv(acc(g['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
img=np.array(Image.open(src/'hero_Material_0_baseColor.png').convert('RGB'))
pos=(pos-[0,pos[:,1].min(),0])*1.2/np.ptp(pos[:,1])
if __name__=='__main__':
 print(p,g['images'],g['materials'],len(tri),len(pos))
 print(pos.min(0),pos.max(0))
 for i,name in enumerate(joints):
  pts=pos[j[np.arange(len(pos)),w.argmax(1)]==i]
  if len(pts):print(name,len(pts),pts.min(0).round(3),pts.max(0).round(3),bind[i,:3,3].round(2))
