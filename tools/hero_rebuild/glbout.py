"""Swaps the body and its texture inside hero.glb. Nodes, skin and every clip keep their exact bytes.
   python glbout.py <old hero.glb> <project dir>"""
import sys,json,struct,io,hashlib,re,numpy as np; from PIL import Image
old,prj=sys.argv[1:3]; hero=prj+'/assets/characters/hero/'
f=open(old,'rb').read(); n=struct.unpack_from('<I',f,12)[0]; g=json.loads(f[20:20+n]); buf=f[28+n:]; bv=g['bufferViews']
m=np.load('mesh.npz'); V,N,U,F,J,W=m['V'].astype('<f4'),m['N'].astype('<f4'),m['UV'].astype('<f4'),m['F'].astype('<u2'),m['J'].astype('u1'),m['W'].astype('<f4')
N/=np.linalg.norm(N,axis=1,keepdims=True); W=np.maximum(W,0); W/=W.sum(1,keepdims=True); assert np.isfinite(V).all() and np.isfinite(N).all() and len(V)<65536 and np.allclose(W.sum(1),1,atol=1e-5)
im=Image.fromarray((np.load('tex.npy')*255+.5).clip(0,255).astype('u1')).convert('RGB'); b=io.BytesIO(); im.save(b,'PNG',optimize=True); png=b.getvalue()
new=[V.tobytes(),N.tobytes(),U.tobytes(),J.tobytes(),W.tobytes(),F.tobytes(),png]; out=b''
for i,d in enumerate(new): bv[i]['byteOffset']=len(out); bv[i]['byteLength']=len(d); out+=d+b'\0'*(-len(d)%4)
first=min(v.get('byteOffset',0) for v in bv[7:]); shift=len(out)-first; rest={i:buf[v['byteOffset']:v['byteOffset']+v['byteLength']] for i,v in enumerate(bv) if i>6}; out+=buf[first:g['buffers'][0]['byteLength']]
for v in bv[7:]: v['byteOffset']+=shift
for i,d in rest.items(): v=bv[i]; assert out[v['byteOffset']:v['byteOffset']+v['byteLength']]==d
A=g['accessors']; 
for i in range(5): A[i]['count']=len(V)
A[0]['min'],A[0]['max']=[float(x) for x in V.min(0)],[float(x) for x in V.max(0)]; A[5]['count']=F.size; g['materials'][0]['doubleSided']=False
out+=b'\0'*(-len(out)%4); g['buffers'][0]['byteLength']=len(out); js=json.dumps(g,separators=(',',':')).encode(); js+=b' '*(-len(js)%4)
open(hero+'hero.glb','wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(out))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(out),0x004E4942)+out); open(hero+'hero_Material_0_baseColor.png','wb').write(png)
p=hero+'hero_Material_0_baseColor.png.import'; t=open(p,newline='').read(); open(p,'w',newline='').write(re.sub(r'"md5": "[0-9a-f]{32}"','"md5": "%s"'%hashlib.md5(np.asarray(im).tobytes()).hexdigest(),t))
print('tris',len(F),'verts',len(V),'png',len(png),'clips',len(g['animations']))
