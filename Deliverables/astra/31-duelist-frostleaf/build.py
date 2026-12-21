import os
os.environ['OPENBLAS_NUM_THREADS']='1'
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import numpy as np,struct,json,hashlib,io
root=Path(__file__).resolve().parent
os.chdir(root)
src=root.parents[2]/'assets/props/sword'
b=(src/'sword.glb').read_bytes()
orig=(src/'sword_Image_0.png').read_bytes()
def parse(b):
 assert b[:4]==b'glTF' and len(b)==struct.unpack_from('<I',b,8)[0]
 n=struct.unpack_from('<I',b,12)[0]
 assert struct.unpack_from('<I',b,20+n)[0]==len(b)-28-n
 return json.loads(b[20:20+n]),b[28+n:]
doc,buf=parse(b)
assert buf[58600:58600+len(orig)]==orig
pos=np.frombuffer(buf,'<f4',4377).reshape(-1,3)
uv=np.frombuffer(buf,'<f4',2918,35016).reshape(-1,2)
tri=np.frombuffer(buf,'<u2',5955,46688).reshape(-1,3)
im=Image.open(io.BytesIO(orig)).convert('RGB')
Path('original.png').write_bytes(orig)
def preview(tex):
 out=np.full((552,180,3),[43,52,75],np.uint8)
 depth=np.full((552,180),-1.)
 xy=pos[:,:2]*[510,-510]+[90,444]
 for t in tri:
  a,c,d=xy[t]
  x,y=np.ceil(np.min(xy[t],0)).astype(int)
  X,Y=np.floor(np.max(xy[t],0)).astype(int)
  if X<x or Y<y: continue
  i,j=c-a;k,l=d-a
  det=i*l-j*k
  if abs(det)<1e-7:continue
  v,u=np.mgrid[y:Y+1,x:X+1]
  f=((u-a[0])*l-(v-a[1])*k)/det
  g=((v-a[1])*i-(u-a[0])*j)/det
  w=np.stack([1-f-g,f,g],-1)
  z=w@pos[t,2].astype(float)
  m=(w.min(-1)>=-1e-6)&(z>depth[v,u])
  U,V=((w[m]@uv[t])*512).astype(int).T%512
  out[v[m],u[m]]=tex[V,U]
  depth[v[m],u[m]]=z[m]
 return Image.fromarray(out)
if not Path('paint.py').exists():
 preview(np.asarray(im)).save('before.png')
 print(pos.min(0),pos.max(0),uv.min(0),uv.max(0))
 quit()
exec(Path('paint.py').read_text())
new=Path('frostleaf.png').read_bytes()
def pad(x,c):return x+c*(-len(x)%4)
data=pad(buf[:58600]+new,b'\0')
doc['bufferViews'][4]['byteLength']=len(new)
doc['buffers'][0]['byteLength']=len(data)
meta=pad(json.dumps(doc,separators=(',',':')).encode(),b' ')
pack=struct.pack
result=b[:8]+pack('<II',28+len(meta)+len(data),len(meta))+b'JSON'+meta+pack('<I',len(data))+b'BIN\0'+data
target=Path('sword_frostleaf.glb')
target.write_bytes(result)
check,bin2=parse(target.read_bytes())
old,oldbuf=parse(b)
for j in (check,old):
 del j['bufferViews'][4]['byteLength'],j['buffers'][0]['byteLength']
assert check==old and oldbuf[:58600]==bin2[:58600]
assert bin2[58600:58600+len(new)]==new
assert (src/'sword.glb').read_bytes()==b and (src/'sword_Image_0.png').read_bytes()==orig
assert Path('original.png').read_bytes()==orig
copy=Image.open(io.BytesIO(bin2[58600:])).convert('RGB')
assert copy.size==im.size==(512,512)
sheet=Image.new('RGB',(560,660),'#151d32')
draw=ImageDraw.Draw(sheet)
font=ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf',17)
for x,title,tex in [(20,'ORIGINAL',im),(290,'FROSTLEAF',copy)]:
 view=preview(np.asarray(tex))
 sheet.paste(view,(x,60))
 sheet.paste(view.resize((54,166),Image.Resampling.LANCZOS),(x+187,446))
 draw.text((x,19),title,font=font,fill='#e4fff9')
draw.text((20,623),'Hakuyo    /    Duelist     +Z    /    Unlit UV preview',font=font,fill='#99b7ca')
sheet.save('comparison.png')
print('PASS',len(result))
Path('SHA256.txt').write_text(''.join(hashlib.sha256(p.read_bytes()).hexdigest()+'  '+str(p.resolve())+'\n' for p in [src/'sword.glb',src/'sword_Image_0.png',target,Path('original.png'),Path('frostleaf.png'),Path('comparison.png')]))
pos=pos.copy()
pos[:,[0,2]]*=-1
preview(np.asarray(copy)).save('reverse.png')
