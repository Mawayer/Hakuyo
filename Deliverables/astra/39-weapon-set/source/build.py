"""Pack 39. Normalized holder coordinates in thousandths. +Y toward the point, +Z faces out."""
from pathlib import Path
from math import sin, cos, pi, atan2, hypot
import numpy as np, io, struct, json, hashlib, shutil
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
MODELS=ROOT/'models'
MODELS.mkdir(exist_ok=True)
# Each cell carries its own brush grain, edge occlusion and diagonal paint planes.
palette = dict(ink='202033',steel='94a3af',edge='edeedf',slate='47546b',silver='c3d6dd',iron='333d53',linen='d9c69e',coal='28233b',
 brass='ba7642',gold='edb956',light='ffe49c',bronze='78442f',wood='77432a',leather='4c2930',red='bc3536',silk='ee6641',
 sea='189ea6',deep='12476a',ice='8cf5ec',snow='effff7',teal='216571',blue='3077bc',azure='33c9e2',jade='64d1a1',
 sun='fff780',violet='5c4796',spark='f9e557',dusk='42376a',fire='fc8934',ember='ab2b29',wind='bafbe2',pine='245849')
def atlas(name):
 rng=np.random.default_rng(int.from_bytes(hashlib.sha256(name.encode()).digest()[:4],'big'))
 out=np.zeros((512,512,3),np.uint8)
 v,u=np.mgrid[:128,:64];x=u/64;y=v/128
 for i,(key,col) in enumerate(palette.items()):
  c=np.array(list(bytes.fromhex(col)))
  q=.88+.13*(1-y)+.06*np.sin((x-y*1.6)*5)+.10*((x+2*y>1)&(x+2*y<1.25))-.10*(y>.82)
  q+=.07*(x<.17)-.08*(x>.85)
  if key in ['leather','wood','brass','bronze']:
   q+=.065*np.sin((x+.025*np.sin(y*8+x*5))*66)+.025*np.cos(120*x-y*7)
  if key in ['red','linen','silk','pine','violet']:
   q+=.023*np.sin(u*2)*np.cos(v*1.5)
  q+=rng.normal(0,.012,q.shape)
  for j in range(12):
   px,py=rng.random(2)
   q+=rng.uniform(-.1,.15)*((np.abs(y-py+.28*(x-px))<.006)&(np.abs(x-px)<rng.uniform(.02,.21)))
  out[i//8*128:i//8*128+128,i%8*64:i%8*64+64]=np.clip(c*q[:,:,None],0,255)
 b=io.BytesIO();Image.fromarray(out).save(b,format='PNG',compress_level=7)
 return b.getvalue()

def start(name):
 global pos,nor,uv,indices,verts,model,profile
 profile=None
 model=name;pos=[];nor=[];uv=[];indices=[];verts={}
def face(points,mat,axis=None,tex=None):
 p=np.array(points,dtype=float)
 n=np.cross(p[1]-p[0],p[2]-p[0]);length=np.linalg.norm(n)
 if length<1e-6: raise ValueError((model,points))
 n=n/length
 if axis is not None and np.dot(n,axis)<0: n=-n;rev=True
 else:rev=False
 if tex is None:
  tex=[(.05,.94),(.95,.94),(.95,.06),(.05,.06)] if len(p)==4 else [(.04,.92),(.96,.92),(.5,.07)]
 i=list(palette).index(mat)
 ids=[]
 for xyz,(x,y) in zip(p,tex):
  point=tuple((xyz*.001).round(7))
  st=((i%8+(x*.88+.06))/8,(i//8+(y*.92+.04))/4)
  norm=tuple(n.round(6))
  key=(point,norm,st)
  if key not in verts:
   verts[key]=len(pos);pos.append(point);nor.append(norm);uv.append(st)
  ids.append(verts[key])
 if rev: ids.reverse()
 for j in range(1,len(ids)-1):indices.extend([ids[0],ids[j],ids[j+1]])
def poly(coords,z0,z1,mat,side='ink',bevel=0,rim='brass',center=None):
 # Convex or star-shaped outline about center, facing either way.
 a=np.array(coords,float);c=a.mean(0) if center is None else np.array(center,float)
 s=1 if z1>z0 else -1
 def pt(p,z):return [p[0],p[1],z]
 for i,p in enumerate(a):
  q=a[(i+1)%len(a)]
  d=q-p;ax=[d[1],-d[0],0]
  if np.dot((p+q)*.5-c,ax[:2])<0:ax=[-v for v in ax]
  h=z1-(z1-z0)*.25 if bevel else z1
  face([pt(p,z0),pt(q,z0),pt(q,h),pt(p,h)],side,ax)
  face([pt(c,z0),pt(p,z0),pt(q,z0)],side,[0,0,-s])
  if bevel:
   b=c+(p-c)*(1-bevel);e=c+(q-c)*(1-bevel)
   face([pt(p,h),pt(q,h),pt(e,z1),pt(b,z1)],rim,[0,0,s])
   p,q=b,e
  face([pt(p,z1),pt(q,z1),pt(c,z1)],mat if type(mat)==str else mat[i%len(mat)],[0,0,s])
def shaft(sections,n=10,cap='iron'):
 # contiguous rings, each tuple gives height, radius, material below
 def vec(i,h,r):return (r*cos(2*pi*i/n),h,r*sin(2*pi*i/n))
 for j,((ya,ra,_),(yb,rb,color)) in enumerate(zip(sections,sections[1:])):
  for i in range(n):
   a,b,c,d=vec(i,ya,ra),vec(i+1,ya,ra),vec(i+1,yb,rb),vec(i,yb,rb)
   face([a,d,c,b],color)
   if j==0:face([(0,ya,0),a,b],cap)
   if j==len(sections)-2:face([(0,yb,0),c,d],cap)
def bevel(rows,metal='steel',edge='edge',shade='slate',thick=20,ratio=.70):
 # rows are y,left x,right x. A sharp double edge and raised central ridge.
 def ring(row):
  y,a,b=row[:3];mid=(a+b)*.5;w=(b-a)*.5;h=row[3] if len(row)>3 else min(thick,w*.69)
  return [(a,y,0),(mid-w*ratio,y,h*.65),(mid,y,h),(mid+w*ratio,y,h*.65),(b,y,0),(mid+w*ratio,y,-h*.65),(mid,y,-h),(mid-w*ratio,y,-h*.65)]
 global profile
 rs=[ring(r) for r in rows]
 if rows[-1][0] in [670,830] and rows[-1][1]==0: profile=rs
 colors=[edge,metal,shade,edge,edge,metal,shade,edge]
 for j,(a,b) in enumerate(zip(rs,rs[1:])):
  for i in range(8):
   t=(i+1)%8
   if a[i]==a[t]: tri=[a[i],b[t],b[i]]
   elif b[i]==b[t]:tri=[a[i],a[t],b[i]]
   else:tri=[a[i],a[t],b[t],b[i]]
   face(tri,colors[i])
 for end,s in [(rs[0],-1),(rs[-1],1)]:
  if end[0]==end[4]:continue
  for i in range(8):face([np.mean(end,axis=0),end[i],end[(i+1)%8]],shade,[0,s,0])
def badge(x,y,w,h,z,height,mat='gold',hi='light',shade='bronze',n=4,angle=0,back=True):
 for side in ([1,-1] if back else [1]):
  pts=[(x+w*sin(i*2*pi/n+angle),y+h*cos(i*2*pi/n+angle),side*z) for i in range(n)]
  for i,p in enumerate(pts):
   q=pts[(i+1)%n]
   face([p,q,(x,y,(z+height)*side)],(mat if i==0 else shade if i<=n/2 else hi),[0,0,side])
   face([p,(p[0],p[1],side*(z-6)),(q[0],q[1],side*(z-6)),q],shade,[p[0]+q[0]-2*x,p[1]+q[1]-2*y,0])
  for i,p in enumerate(pts):
   q=pts[(i+1)%n]
   face([(x,y,(z-6)*side),(p[0],p[1],(z-6)*side),(q[0],q[1],(z-6)*side)],shade,[0,0,-side])
def wing(rows,metal='brass',edge='light',shade='bronze',thick=16,mirror=True,ratio=.68):
 for s in ([1,-1] if mirror else [1]):
  bevel([(y,min(a*s,b*s),max(a*s,b*s)) for y,a,b in rows],metal,edge,shade,thick,ratio)
def inlay(path,z,material,both=True):
 # Project narrow foil onto the blade facets rather than leaving a card over the face.
 def height(x,y):
  for r,t in zip(profile,profile[1:]):
   if r[0][1]<=y<=t[0][1]:
    u=(y-r[0][1])/(t[0][1]-r[0][1])
    cross=np.array(r[:5])*(1-u)+np.array(t[:5])*u
    return float(np.interp(x,cross[:,0],cross[:,2]))+.95+(z%1)*.5
  raise ValueError((model,x,y))
 for s in ([1,-1] if both else [1]):
  for (x,y,w),(xx,yy,v) in zip(path,path[1:]):
   if abs(y-yy)<.0001:continue
   stops=sorted([0,1]+[(r[0][1]-y)/(yy-y) for r in profile if min(y,yy)<r[0][1]<max(y,yy)])
   def knot(t,sgn):
    a=x+(xx-x)*t+sgn*(w+(v-w)*t);b=y+(yy-y)*t
    return (a,b,s*height(a,b))
   for a,b in zip(stops,stops[1:]):
    for l,r in [(-1,0),(0,1)]:
     face([knot(a,l),knot(a,r),knot(b,r),knot(b,l)],material,[0,0,s])
def save(kind):
 global model
 if kind=='shield':
  # +X in the holder is skyward on the blocking arm. Preserve the +Z facing.
  pos[:]=[(y,-x,z) for x,y,z in pos];nor[:]=[(y,-x,z) for x,y,z in nor]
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
 doc=dict(asset=dict(version="2.0",generator="Hakuyo / Astra 39"),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name=model)],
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

def pike(i):
 start(['p1_driftwood','p2_dawnbell','p3_tidecrest','p4_shrine_iron','p5_stormfork'][i])
 wrap=['leather','red','deep','ink','dusk'][i]
 brass=['steel','brass','gold','gold','spark'][i]
 wood=['wood','wood','teal','iron','violet'][i]
 band=['slate','linen','ice','red','violet'][i]
 shaft([(-330,8,0),(-315,22,'steel'),(-300,24,'iron'),(-291,24,brass),(-285,19,'leather'),(-110,17,wood),(-106,21,brass),(-95,21,band),(-91,20,'iron'),(91,20,wrap),(98,22,'iron'),(108,22,brass),(114,18,band),(243,18,wood),(247,24,brass),(263,24,wrap),(271,20,brass),(330,18,'iron')],8)
 for y in [-75,-45,-15,15,45,75]:
  shaft([(y-2,20.4,0),(y+1,21,wrap if i==0 else band),(y+3,20.4,'ink')],8,wrap)
 if i:
  # Cloth hung below the socket, swept away from the hand.
  bevel([(134,-96,-96),(164,-89,-51),(190,-80,-32),(220,-52,-24),(249,-40,1),(260,-20,3)],wrap,band,wrap,7,.84)
  bevel([(162,-45,-45),(193,-43,-12),(232,-34,-4),(255,-14,-6)],wrap,band,wrap,6,.83)
 if i==0:
  bevel([(268,-19,19),(318,-39,39),(375,-59,59),(483,-47,47),(605,-18,18),(670,0,0)],'steel','silver','slate',18)
  wing([(284,10,19),(309,15,69),(339,42,83),(363,82,82)],'slate','silver','iron',13)
  shaft([(265,21,0),(278,27,'steel'),(298,27,'iron'),(303,24,'steel')],8)
  badge(0,335,13,28,18,5,'brass','linen','bronze')
 elif i==1:
  bevel([(265,-18,18),(319,-50,50),(403,-33,33),(490,-61,61),(578,-39,39),(670,0,0)],'silver','edge','steel',18)
  wing([(288,4,17),(322,19,72),(356,42,111),(412,90,120),(454,122,122)],'brass','light','bronze',17)
  wing([(334,12,26),(367,19,59),(393,41,75),(421,77,77)],'silver','edge','slate',14)
  inlay([(0,348,5),(0,506,3),(0,586,.5)],18.4,'gold')
  badge(0,319,38,57,21,6)
  badge(0,319,22,36,27,5,'red','silk','ember')
 elif i==2:
  bevel([(260,-19,19),(321,-42,42),(396,-30,30),(520,-54,54),(617,-23,23),(670,0,0)],'azure','snow','deep',17,.57)
  wing([(292,8,24),(343,21,90),(409,73,105),(518,71,102),(574,85,92),(606,92,92)],'sea','snow','blue',14,ratio=.46)
  wing([(371,67,70),(421,81,121),(470,120,120)],'ice','snow','sea',10)
  inlay([(0,374,6),(0,518,4),(0,600,.6)],17.3,'snow')
  badge(0,320,39,62,17,10,'gold','light','brass')
  badge(0,320,25,44,27,6,'azure','snow','deep')
 elif i==3:
  bevel([(254,-16,16),(320,-45,45),(428,-57,57),(473,-38,38),(505,-73,73),(591,-57,57),(670,0,0)],'iron','light','ink',20,.68)
  wing([(284,96,96),(324,55,110),(365,28,121),(454,72,112),(481,103,103)],'red','gold','iron',18,ratio=.56)
  wing([(344,0,20),(361,15,88),(389,15,102),(402,101,101)],'gold','light','brass',24)
  inlay([(0,300,7),(0,410,6),(12,452,5),(-18,512,6),(11,557,5),(0,612,2)],20.2,'gold')
  for side in [-1,1]:
   inlay([(-16,512,3),(side*42,544,2)],20.3,'gold')
  badge(0,358,45,81,25,7)
  badge(0,358,24,54,32,4,'red','silk','ember')
 else:
  bevel([(264,-17,17),(336,-53,53),(450,-42,28),(416+55,-73,21),(554,-18,60),(670,0,0)],'violet','sun','dusk',17,.6)
  wing([(302,0,10),(358,16,81),(440,65,123),(427+24,69,93),(549,99,99)],'spark','sun','violet',14)
  wing([(375,2,12),(429,14,56),(473,36,61),(560,87,87)],'slate','spark','violet',11)
  inlay([(1,344,4),(13,412,12),(-30,480,10),(7,501,8),(-6,526,8),(8,601,1)],17.4,'sun')
  badge(0,329,45,61,19,9,'violet','spark','ink',6)
  badge(0,329,26,43,27,7,'spark','snow','gold')
 save('pike')

def sword(i,dual):
 start(['s1_driftwood','s2_first_light','s3_frostleaf','s4_shrine_iron','s5_cinder','s5_gale'][i]+('_dual' if dual else ''))
 grip=['leather','red','deep','ink','ember','pine'][i]
 band=['bronze','brass','gold','gold','gold','light'][i]
 center=['steel','gold','azure','red','fire','jade'][i]
 if dual:
  shaft([(66.984,1,0),(82,23,grip),(104,37,grip),(132,38,grip),(145,43,band),(153,41,'ink'),(181,38,grip)],10)
 else:
  shaft([(-170,16,0),(-149,48,band),(-121,51,'iron'),(-107,44,band),(-102,38,'ink'),(111,37,grip),(119,42,'ink'),(130,45,band),(163,43,'iron'),(186,38,'iron')],10)
  for a in range(-87,100,33):
   shaft([(a-5,38.2,0),(a,39.5,grip),(a+4,38.2,'ink')],8)
  badge(0,-138,22,22,48,5,center,'linen',grip,4)
 # Axial limits preserve the AABB sampled by CharacterVisual.
 if i==0:
  bevel([(169,-76,76),(225,-89,89),(678,-88,88),(757,-54,55),(830,0,0)],'steel','edge','slate',20,.62)
  inlay([(0,206,4),(0,672,3),(0,751,.5)],20.2,'silver')
  wid=91 if dual else 134;lo=146 if dual else 126
  poly([(-wid,lo+6),(-wid+9,lo),(wid-9,lo),(wid,lo+6),(wid,181),(-wid,181)],-42,42,'bronze','leather',.16,'brass')
  badge(0,157,28,24,44,6,'slate','steel','iron',6)
 elif i==1:
  bevel([(162,-67,67),(242,-97,97),(354,-69,69),(591,-73,73),(699,-111,111),(830,0,0)],'silver','edge','steel',21,.65)
  wing([(148,12,42),(178,16,99),(221,51,112),(281,111,111)],'brass','light','bronze',31)
  wing([(189,35,45),(219,30,63),(247,39,79),(280,77,77)],'silver','edge','gold',17)
  inlay([(0,238,12),(0,401,4),(0,613,3),(0,695,14),(0,753,1)],21.2,'gold')
  badge(0,195,54,68 if not dual else 49,34,8,'gold','light','brass')
  badge(0,198,29,31,43,4,'red','silk','ember')
 elif i==2:
  bevel([(172,-52,52),(258,-91,91),(369,-62,62),(536,-111,111),(668,-85,85),(830,0,0)],'azure','snow','deep',20,.67)
  wing([(154,5,26),(186,25,70),(266,64,106),(338,109,109)],'ice','snow','blue',24)
  inlay([(0,224,4),(0,398,6),(0,629,5),(0,738,1)],20.25,'snow')
  for side in (-1,1):
   for a,wid in [(345,42),(446,63),(542,61)]:
    inlay([(0,a,1),(side*wid*.46,a+39,11),(side*wid,a+101,1)],20.6,'snow')
  badge(0,214,44,66,27,10)
  badge(0,215,26,42,36,7,'azure','snow','blue')
 elif i==3:
  bevel([(168,-86,77),(244,-104,84),(483,-91,60),(529,-116,105),(698,-103,104),(724,-76,80),(787,-81,45),(830,0,0)],'slate','light','ink',21,.78)
  wing([(146,9,19),(175,3,112),(214,26,110),(246,87,110),(272,109,109)],'gold','light','bronze',28)
  inlay([(0,212,9),(-6,356,5),(20,405,6),(-30,526,7),(0,601,5),(-8,697,8),(9,774,1)],21.5,'gold')
  inlay([(-26,525,5),(10,544,3),(57,533,2)],21.9,'light')
  inlay([(16,405,4),(55,387,2)],21.7,'gold')
  badge(0,191,69,58 if not dual else 45,34,7,'gold','light','brass',6)
  badge(0,204,37,47,42,6,'red','silk','ember')
  badge(0,683,31,65,22,4)
 elif i==4:
  bevel([(172,-72,78),(334,-108,50),(420,-73,69),(449,-105,78),(593,-39,106),(662,-58,112),(758,13,79),(830,0,0)],'fire','light','ember',21,.69)
  wing([(150,7,35),(200,26,103),(261,71,109),(315,106,106)],'ember','gold','red',20)
  inlay([(0,210,6),(-29,345,8),(4,420,6),(-20,461,10),(41,593,12),(26,652,9),(49,722,1)],21.5,'sun')
  badge(0,207,50,61,28,9,'gold','light','brass')
  badge(0,215,30,40,37,8,'fire','sun','red')
 else:
  bevel([(178,-46,54),(309,-60,98),(415,-19,111),(558,-50,92),(684,-109,50),(745,-47,20),(830,0,0)],'jade','snow','pine',20,.64)
  wing([(148,8,16),(172,13,70),(206,24,111),(281,83,105),(316,105,105)],'teal','wind','pine',24)
  inlay([(0,211,2),(31,315,5),(46,415,7),(21,562,7),(-32,684,9),(-20,732,1)],20.2,'snow')
  badge(0,203,53,53,29,9,'gold','light','brass',6)
  badge(0,203,30,41,39,7,'jade','wind','pine')
 save('sword')

def shield(i):
 start(['k1_driftwood','k2_dawnbell','k3_shrine_iron'][i])
 boundary=[[(0,500),(335,375),(340,165),(285,-117),(176,-351),(0,-500)],
 [(0,500),(160,395),(366,420),(342,240),(369,172),(326,-95),(177,-310),(0,-500)],
 [(0,500),(135,384),(292,483),(391,303),(332,201),(395,158),(335,-106),(230,-177),(202,-280),(0,-500)]][i]
 pts=np.array(boundary+[(-x,y) for x,y in boundary[-2:0:-1]],float)
 metal=['steel','silver','gold'][i]
 base=['wood','slate','iron'][i]
 band=['leather','red','ember'][i]
 def strip(ra,za,rb,zb,mat,normal):
  for j,p in enumerate(pts):
   q=pts[(j+1)%len(pts)]
   ax=[*((p+q)*.5),normal] if not normal else [0,0,normal]
   face([[*(p*ra),za],[*(q*ra),za],[*(q*rb),zb],[*(p*rb),zb]],mat if isinstance(mat,str) else mat[j%len(mat)],ax)
 levels=[(1,9,'iron'),(1,60,'iron'),(.962,82,metal),(.91,84,'slate' if not i else 'brass'),(.87,66,'ink'),(.815,69,band),(.79,71,'iron'),(.71,88,base),(.28,106,base)]
 for j,((ra,za,_),(rb,zb,col)) in enumerate(zip(levels,levels[1:])):
  strip(ra,za,rb,zb,col,0 if j==0 else 1)
 strip(1,9,.93,-8,'slate',-1)
 for j,p in enumerate(pts):
  q=pts[(j+1)%len(pts)]
  face([(*(.28*p),106),(*(.28*q),106),(0,0,110)],'iron',[0,0,1])
  face([(*(.93*p),-8),(*(.93*q),-8),(0,0,-8)],'leather',[0,0,-1])
  if j%2==0 or i==0:
   badge(*(p*.934),14,14,85,7,metal,'edge','slate',6,0,False)
 for x in [-68,68]:
  poly([(x-14,-141),(x+14,-141),(x+14,141),(x-14,141)],-6,-30,'wood','leather',.14,'bronze')
 if i==0:
  poly([(0,363),(31,319),(36,-272),(0,-386),(-36,-272),(-31,319)],75,113,'iron','slate',.28,'steel')
  badge(0,49,142,144,114,19,'iron','slate','ink',8,0,False)
  badge(0,49,110,110,135,39.503,'steel','silver','slate',8,0,False)
 elif i==1:
  for s in [-1,1]:
   for j in range(2):
    poly([(s*34,35-j*100),(s*(254-j*35),219-j*134),(s*(233-j*33),78-j*130),(s*33,-64-j*98)],69,110,'silver','iron',.19,'gold')
  badge(0,24,59,343,112,29,'gold','light','brass',4,0,False)
  badge(0,24,235,47,114,28,'gold','light','brass',4,0,False)
  badge(0,24,93,121,142,13,'brass','gold','bronze',4,0,False)
  badge(0,24,58,88,155,19.503,'red','silk','ember',4,0,False)
 else:
  for s in [-1,1]:
   for j in range(3):
    poly([(s*54,89-j*104),(s*(288-29*j),261-j*152),(s*(224-34*j),95-j*130),(s*75,-8-j*100)],74,111,['gold','brass','light','gold'],'bronze',.22,'light')
  poly([(0,393),(84,241),(53,38),(74,-199),(0,-378),(-75,-199),(-52,38),(-83,241)],82,119,'red','brass',.22,'gold')
  badge(0,20,171,182,122,13,'gold','light','brass',8,0,False)
  badge(0,20,134,147,135,16,'ink','slate','iron',8,0,False)
  badge(0,20,86,120,151,23.503,'gold','light','brass',4,0,False)
 save('shield')

if __name__=='__main__':
 for i in range(5):pike(i)
 for i in range(6):
  for dual in [False,True]:sword(i,dual)
 for i in range(3):shield(i)

