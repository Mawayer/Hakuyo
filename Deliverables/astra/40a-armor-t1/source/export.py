from hero import *
from copy import deepcopy
import io
looks=base/'looks'
looks.mkdir(exist_ok=True)
def chunk(t,b,f):
 b+=f*((-len(b))%4)
 return struct.pack('<I4s',len(b),t)+b
def body(label,im):
 gg=deepcopy(g)
 index=gg['images'][0]['bufferView']
 v=gg['bufferViews'][index]
 start=v['byteOffset'];end=start+v['byteLength'];end+=(-end)%4
 native=buf[start:start+v['byteLength']]
 if im is None:
  result=f
  im=img
 else:
  stream=io.BytesIO(); Image.fromarray(im).save(stream,'PNG')
  png=stream.getvalue()
  v['byteLength']=len(png)
  png+=bytes((-len(png))%4)
  binary=buf[:start]+png+buf[end:]
  for view in gg['bufferViews']:
   if view.get('byteOffset',0)>=end:view['byteOffset']+=len(binary)-len(buf)
  gg['buffers'][0]['byteLength']=len(binary)
  gg['images'][0]['name']=label+'_albedo'
  chunks=chunk(b'JSON',json.dumps(gg,separators=(',',':')).encode(),b' ')+chunk(b'BIN\0',binary,b'\0')
  result=struct.pack('<4sII',b'glTF',2,len(chunks)+12)+chunks
 fn=looks/(label+'.glb'); fn.write_bytes(result)
 raw=fn.read_bytes(); nn=struct.unpack_from('<I',raw,12)[0]; doc=json.loads(raw[20:20+nn]);b=raw[28+nn:]
 for i,view in enumerate(doc['bufferViews']):
  v=g['bufferViews'][i]
  subset=b[view.get('byteOffset',0):view.get('byteOffset',0)+view['byteLength']]
  if i==index:
   assert np.array_equal(np.array(Image.open(io.BytesIO(subset)).convert('RGB')),im)
  else:
   assert subset==buf[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]
 assert doc['skins']==g['skins'] and doc['accessors']==g['accessors'] and doc['animations']==g['animations']
 print(label,len(result),'bytes, non-image views preserved',len(g['bufferViews'])-1)
body('castaway',None)
for name in ['guardian','duelist']:
 layers=[np.array(Image.open(base/'items'/(name+'_'+slot+'.png'))) for slot in ['armor','boots']]
 assert not (layers[0][:,:,3]&layers[1][:,:,3]).any()
 for i in range(4):
  actual=np.array(Image.open(base/'qa'/(name+'_'+str(i)+'.png')).convert('RGB'))
  expected=img.copy()
  for k,layer in enumerate(layers):
   if i&(1<<k):
    expected[layer[:,:,3]>0]=layer[layer[:,:,3]>0,:3]
  assert np.array_equal(actual,expected)
  if i: body(name+'_'+['','armor','boots','set'][i],expected)
print('8/8 in-engine layer readbacks pixel-exact')
