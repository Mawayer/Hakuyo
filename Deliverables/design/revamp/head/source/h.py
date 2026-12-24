import sys,json,struct,io,numpy as np
from PIL import Image
import os; R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),*['..']*5)).replace(os.sep,'/')+'/'; G=R+'Deliverables/neon/45-hero-reimagine/model/hero_reimagine_test.glb'; H=os.environ.get('HERO',R+'assets/characters/hero/hero.glb')
KT={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}; KW={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def load(p):
    f=open(p,'rb').read(); n=struct.unpack_from('<I',f,12)[0]; return json.loads(f[20:20+n]),f[28+n:]
def acc(g,b,i):
    a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; w=KW[a['type']]; return np.frombuffer(b,KT[a['componentType']],a['count']*w,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,w)
def mesh(p):
    g,b=load(p); pr=g['meshes'][0]['primitives'][0]; m={k:acc(g,b,i) for k,i in pr['attributes'].items()}; m['F']=acc(g,b,pr['indices']).reshape(-1,3).astype(int); im=g['images'][0]
    v=g['bufferViews'][im['bufferView']]; m['img']=np.asarray(Image.open(io.BytesIO(b[v['byteOffset']:v['byteOffset']+v['byteLength']])).convert('RGB'))/255.; return m
def comps(n,F):
    p=np.arange(n)
    def r(i):
        while p[i]!=i: p[i]=p[p[i]]; i=p[i]
        return i
    for a,b,c in F: q=r(a); p[r(b)]=q; p[r(c)]=q
    return np.array([r(i) for i in range(n)])
def weld(V,e=1e-5): return np.unique(np.round(V/e).astype(np.int64),axis=0,return_index=True,return_inverse=True)[1:]
def facecol(m,k=12):
    b=np.random.default_rng(1).dirichlet([1,1,1],k); uv=(m['TEXCOORD_0'][m['F']][:,None]*b[None,:,:,None]).sum(2); S=np.array(m['img'].shape[1::-1]); px=np.clip((uv*S).astype(int),0,S-1); return np.median(m['img'][px[...,1],px[...,0]],1)
