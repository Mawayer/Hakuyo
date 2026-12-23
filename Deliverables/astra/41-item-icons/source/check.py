"""Check alpha edges, atlas lookups, two file sets, ID coverage and overlap."""
from pathlib import Path
from PIL import Image
import hashlib,json,csv,re
import numpy as np
root=Path(__file__).resolve().parents[1]
src=json.loads((root/'atlas.json').read_text('utf8'))
atlas=np.array(Image.open(root/src['atlas']))
assert atlas.shape==(src['height'],src['width'],4)
rows=src['entries']
data=list(csv.DictReader((root/'items.csv').open(encoding='utf-8-sig')))
assert data==[{k:str(v) for k,v in r.items()} for r in rows]
assert len(rows)==len({r['id'] for r in rows})==88
plan=root.parents[1]/'design/world-systems/plan.md'
if plan.exists():
 literal=set(re.findall(r"\b(?:pot_hp|mat|qitem|arm_t1|sec_t1|wpn_t1|cos|item_leaf|item_checkpoint)_[a-z0-9_]+\b",plan.read_text('utf8')))
 assert literal=={r['id'] for r in rows if r['source']=='plan'},literal
 print(len(literal),'literal plan IDs')
all_images=set()
def read(rel):
 im=Image.open(root/rel)
 assert im.mode=='RGBA'
 return im
for n in (128,64):
 assert {f.name for f in (root/'png'/str(n)).glob('*.png')}=={r['id']+'.png' for r in rows}
 for r in rows:
  f=r['png'+str(n)];assert Path(f).stem==r['id']
  im=read(f)
  assert im.size==(n,n)
  px=np.array(im)
  assert px[:,:,3].min()==0 and px[:,:,3].max()==255
  assert max(px[0,:,3].max(),px[-1,:,3].max(),px[:,0,3].max(),px[:,-1,3].max())<64, f
  sig=hashlib.sha256(px.tobytes()).hexdigest()
  assert sig not in all_images
  all_images.add(sig)
  if n==128:
   x,y,w,h=(r[k] for k in ['x','y','w','h'])
   assert w==h==128
   delta=abs(atlas[y:y+h,x:x+w].astype(int)-px.astype(int))
   assert delta.max()<=1,(f,delta.max())
   atlas[y:y+h,x:x+w]=0
assert not atlas.any()
print(len(all_images),'distinct RGBA images, 88 atlas regions, clear gutters and CSV verified')
for which in ('frame_common','frame_uncommon','frame_rare','marker_quest'):
 a=np.array(read('png/128/'+which+'.png'))[:,:,3]>127
 overlap=[]
 for r in rows:
  if r['kind']!='item' or (which=='marker_quest' and r['group']!='Quest bag & archive'):continue
  px=np.array(read(r['png128']).resize((104,104)))[:,:,3]>127
  overlap.append(((a[12:-12,12:-12]&px).sum()/px.sum(),r['id']))
 v,k=max(overlap)
 print(which,'max overlap %.2f%%'%(v*100),k,'pikes %.2f%%'%(max([o for o,i in overlap if 'pike' in i] or [0])*100))

