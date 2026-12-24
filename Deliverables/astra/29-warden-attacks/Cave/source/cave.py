from PIL import Image, ImageDraw
import numpy as np, random as r, json
from math import *
from pathlib import Path
import os
os.chdir(Path(__file__).resolve().parents[1])
r.seed(208)
rng=np.random.default_rng(281)
pal={
'Joinery':'573331 885033 bd7c43 edbd77 33425b 586884 273049 f0d6a1 173c59 f9a337 d74122 ffe999 786256 29212d b15336 458985',
'Festival':'671f2b b23022 f3481c ffbe46 193644 2e5961 49837e ffe2a8 543231 83503a db9b57 fffbd0 817e83 352232 c64926 ff8b21',
'Salvage':'422737 734032 a36241 d29553 926348 c28a5c 302532 f5cf90 ffe3ab a53729 326a78 7b8586 fcb245 683441 db5942 1c4252',
'Shore':'eec788 c79363 4c4654 776979 99847c 40313a 86543c 20464a 306559 578c56 91ae55 b9bd53 fff6cb 299eae 68d0c1 fbf3da'}
A=np.array
U=A([0.,1,0])
def unit(a):return a/max(np.linalg.norm(a),1e-9)
def rot(t):
 t=radians(t)
 return A([[cos(t),0,sin(t)],[0,1,0],[-sin(t),0,cos(t)]])
parts={};group={}
def start(name,k):
 global part
 part=[]
 parts[name]=part;group[name]=k
def face(ps,i,ref=None,v=1,uv=None):
 p=A(ps);n=unit(np.cross(p[1]-p[0],p[2]-p[0]))
 if np.linalg.norm(n)<.9:return
 if ref is not None and n@(p.mean(0)-ref)<0:n=-n
 if uv is None:uv=[(0,1),(1,1),(1,0),(0,0)] if len(p)==4 else [(0,1),(1,1),(.5,0)]
 tex=(A(uv)*.92+.04+A([i%4,i//4]))/4
 V=np.column_stack([p,np.tile(n,(len(p),1)),tex,np.broadcast_to(v,(len(p),))])
 for j in range(1,len(p)-1):
  part.append(V[[0,j+1,j] if n@np.cross(p[j]-p[0],p[j+1]-p[0])>0 else [0,j,j+1]])
def box(c,s,i,R=np.eye(3),v=1):
 p=A([[a,b,d] for d in (-1,1) for b in (-1,1) for a in (-1,1)])*A(s)*.5@R.T+c
 for f in [[0,1,3,2],[4,5,7,6],[0,4,6,2],[1,5,7,3],[4,5,1,0],[2,3,7,6]]:face(p[f],i,c,v)
def pole(a,b,w,i,end=None,N=6,v=1):
 a=A(a);b=A(b);q=unit(b-a);u=unit(np.cross(q,U if abs(q[1])<.93 else [1,0,0]));h=np.cross(u,q)
 if N==4 and end==None:
  box((a+b)/2,(np.linalg.norm(b-a),w,w),i,np.column_stack([q,h,u]),v);return
 ring=A([cos(t)*u+sin(t)*h for t in np.arange(N)*2*pi/N])
 P=a+w*ring;Q=b+ring*(w if end==None else end)
 for j in range(N):
  face([P[j-1],P[j],Q[j],Q[j-1]],i,(a+b)*.5,v)
  for T in ([P,Q] if N!=10 else []):
   if j>=2:face([T[0],T[j-1],T[j]],i,(a+b)*.5,v)
def beam(a,b,w,i):pole(a,b,w,i,N=4)
def lamp(x,y,z,k=9):
 pole((x,y-.23,z),(x,y+.23,z),.12,13,N=8)
 for j,(h,H,w,W) in enumerate([(-.18,-.11,.115,.17),(-.11,.11,.17,.17),(.11,.18,.17,.115)]):
  pole((x,y+h,z),(x,y+H,z),w,k,W,10)
 pole((x,y-.23,z),(x,y-.35,z),.025,10,.048)
def roof(w,d,y,rise,sh=False,straw=False):
 # swept eaves, ridge caps and bargeboards
 for side in [-1,1]:
  def pt(a,t):return [a*(w-.23*(1-t)),y+rise*(1-t)**1.65+.22*t**5+.18*abs(a)**4,side*d*t]
  for j in range(5):
   t=j/5;T=t+.2
   for a in [-1,-.5,0,.5]:
    face([pt(a,T),pt(a+.5,T),pt(a+.5,t),pt(a,t)],5 if sh else (14 if straw else 4),[0,y-2,0])
   for a in [-1,1]:beam(pt(a,t),pt(a,T),.145,4 if sh else 0)
  for a in [-1,-.5,0,.5]:
   b=pt(a,1);c=pt(a+.5,1)
   beam(b,c,.19,4 if sh else 0);beam(A(b)+U*.09,A(c)+U*.09,.052,3 if sh else 2)
  for a in [-1,1]:
   for t in (0,1):
    box(pt(a,t),(.19,.21,.22),3 if sh else 2)
  for j in range(-6,7,2):
   a=j/8
   for t,T in [(0,.4),(.4,.8),(.8,1)]:
    beam(A(pt(a,t))+U*.028,A(pt(a,T))+U*.028,.047,6 if sh else (1 if straw else 5))
 for a in [-1,-.5,0,.5]:beam(pt(a,0),pt(a+.5,0),.23,4 if sh else 6)
def ring(x,y,z,w,d,i,N=18,a=0,b=2*pi):
 for j in range(N):
  def p(k,h):
   u=a+(b-a)*k/N
   return [x+(w+h)*cos(u),y,z+(w+h)*sin(u)]
  face([p(j,0),p(j+1,0),p(j+1,d),p(j,d)],i,[x,y-1,z])
def disc(x,y,z,w,i,N=8):
 pole([x,y,z],[x,y,z+.04],w,i,N=N)
def poly(x,y,z,w,d,h,c,N=6,top=.8,shift=.0):
 pts=[np.array([cos(k*2*pi/N)*w/2,0,sin(k*2*pi/N)*d/2]) for k in range(N)]
 base=A(pts)+[x,y,z];peak=A(pts)*top+[x+shift,y+h,z]
 for k in range(N):
  face([base[k-1],base[k],peak[k],peak[k-1]],c,[x,y+h/2,z],[.62,.62,1,1])
  face([peak[k-1],peak[k],[x+shift,y+h,z]],c,[x,y,z])
from collections import defaultdict
import csv,sys
from PIL import ImageFilter
r.seed(15)
R=r.uniform
src=Path('source')
with open(src/'reuse.bin','rb') as f:
 for n,k,nv,ni in json.loads((src/'reuse.json').read_text()):
  v=np.fromfile(f,'<f4',nv*9).reshape(-1,9);idx=np.fromfile(f,'<i4',ni)
  parts[n]=[v[idx]];group[n]=k
rooms=[('Sea-Mouth Landing',0,141,18,22),('Outer Floodgate',-4,115,18,18),('Drowned Causeway',2,88,16,24),('Lantern Cistern',5,60,20,20),("Bell-Keeper’s Nave",-1,34,20,20),('Tide Cave Shrine',0,14,8,8),('Sea-Gate',0,-2,16,16)]
joins=[-2,-1,4,2,0,0]
packs=[['MMM','MMC'],['MMCC'],['MMMC','MMBB'],['MMMC','MMUBss'],['EMMBUss'],[],['W']]
types=dict(M='Melee',C='Caster',B='BurnCaster',U='Summoner',s='ShadeReserve',E='Elite',W='BellWarden')
colors=dict(M='e5924e',C='9589ec',B='ed6a53',U='723dab',s='527e94',E='ca3b31',W='852b39')
marks=[];bounds=[];route=[];checks=[];links=[];walls=[];frames=[]
def pin(n,x,z,code=''):
 marks.append([n,x,0,z,code])
def solid(n,x,y,z,w,h,d):
 bounds.append([n,x,y,z,w,h,d])
def rail(x,z,X,Z):
 if abs(x-X)+abs(z-Z)<.01:return
 solid('Rim',(x+X)/2,.88,(z+Z)/2,abs(x-X)+.085,2.32,abs(z-Z)+.085)
pin('Entry',0,150,'Entry');pin('ShioriJoin',1.12,150,'Shiori')
pin('ShrineRespawn',0,13,'Shrine');pin('ShioriReform',1.1,13.7,'Shiori')
pin('BossEntry',0,5.2,'Entry');pin('BossShiori',1.28,5.22,'Shiori')
pin('WestBell',-4.8,-1,'Bell');pin('NorthTorii',0,-9.8)
pin('SouthSeal',0,5.94);pin('Exit',0,-12.5,'Exit')
route=[[0,150]]
for j,(name,x,z,w,d) in enumerate(rooms):
 n='R'+str(j+1);l=x-w/2;h=x+w/2;a=z-d/2;b=z+d/2
 pin(n+'/Centre',x,z)
 pin(n+'/In',joins[j-1] if j else 0,b-.8)
 pin(n+'/Out',joins[j] if j<6 else 0,a+.4)
 solid(n,x,-.25,z,w,.5,d)
 for X in [l,h]:rail(X,a,X,b)
 for Z,gap in [(a,joins[j] if j<6 else 0),(b,joins[j-1] if j else None)]:
  if gap is None:rail(l,Z,h,Z)
  else:rail(l,Z,gap-2,Z);rail(gap+2,Z,h,Z)
 gap=joins[j] if j<6 else 0
 f=rooms[j+1][2]+rooms[j+1][4]/2 if j<6 else -14
 links.append((gap,(a+f)/2,a-f))
 solid(n+'Bridge',gap,-.25,(a+f)/2,4,.5,a-f)
 for s in [-2,2]:rail(gap+s,a,gap+s,f)
 if j==6:rail(-2,f,2,f)
 route.extend([[x,z],[gap,a],[gap,f]]) if j<6 else route.extend([[0,5.2],[0,0],[0,-12.5]])
 for k,pack in enumerate(packs[j]):
  zz=z+((3.8-7.6*k) if j in [0,2] else 0)
  u=0
  for m,code in enumerate(pack):
   dx,dz=[(-1.65,1.25),(1.65,1.25),(0,-.56),(-3,-2.5),(3,-2.5),(-4,1),(4,1)][m]
   if code in 'BCU':
    dx,dz=([0,-2.8] if sum(q in 'BCU' for q in pack)==1 else [(-1 if u==0 else 1)*2.67,-2.8]);u+=1
   if code=='s':dx,dz=(-4.28 if m==len(pack)-1 else 4.28),2.41
   if code=='W':dx,dz=0,.2
   pin(n+'/'+('Wave' if j==3 else 'Pack')+str(k+1)+'/'+types[code]+str(m+1),x+dx,zz+dz,code)
  if j<5:checks.append([n+str(k+1),x,zz,6])
 frames.append([n,x,0,z,9.4])
frames.extend([['Landing',-4,1.2,135,9.4],['Floodgate',-4,1,109,9.4],['Causeway',-3,.65,89,9.4],['Cistern',-1,.6,54,9.4],['Nave',-6.22,1.3,26,9.4],['Checkpoint',-1,1,14,8.272],['WestBell',-4,1.5,-1,9.4],['Arena',0,1,-2,19.8]])
with open('anchors.csv','w',newline='') as a:
 o=csv.writer(a);o.writerow(['marker','x','y','z','guide']);o.writerows(marks)
def color(c):return A(list(bytes.fromhex(c)))/255.
def begin(tag):
 global groups,items,shades,lights,storeid
 storeid=tag;groups=defaultdict(list);items=[];shades=[];lights=[]
def inject(n,m,tid,c='ffffff',effect=0,shadow=True):
 m=m.copy()
 if tid<4:m[:,6]+=tid
 else:m[:,6:8]=[4.5,effect]
 g=np.column_stack([m[:,:8],m[:,8:9]*color(c)])
 if storeid=='TideCave' and n.startswith('R'):
  x,_,z=m[:,:3].mean(0)
  n='Cell_%d_%d'%(int((x+48)//12),int((z+18)//10))
 groups[n].append(g)
 if shadow and storeid=='TideCave':
  P=m[:,:3]
  H=np.maximum(0,P[:,1:2])
  shades.append((P[:,[0,2]]+H*[.56,.38]+[24,18])*10)
def put(g,n,x,z,y=0,t=0,s=1,c='ffffff',shadow=True):
 m=np.concatenate(parts[n]).copy()
 m[:,:3]=(m[:,:3]*s)@rot(t).T+[x,y,z]
 m[:,3:6]=(m[:,3:6]/s)@rot(t).T
 inject(g,m,list(pal).index(group[n]),c,shadow=shadow)
 items.append((g,n,x,y,z,t,s))
def slab(g,x,y,z,w,h,d,c,e=0,t=0,shadow=False):
 start('_','Shore');box([x,y,z],[w,h,d],2,rot(t))
 inject(g,np.concatenate(part),4,c,e,shadow)
def ink(g,c,e=0,shadow=False):
 inject(g,np.concatenate(part),4,c,e,shadow)
def photo(tag):
 img=Image.new('RGB',(480,1800),(255,0,0))
 pen=ImageDraw.Draw(img)
 for arr in shades:
  for a in arr.reshape(-1,3,2):pen.polygon(list(map(tuple,a)),(124,0,0))
 a=img.getchannel('R').filter(ImageFilter.GaussianBlur(1.25))
 channels=[a]
 for index in [0,1]:
  ch=Image.new('L',img.size)
  dr=ImageDraw.Draw(ch)
  for x,z,d,i in lights:
   if index!=i:continue
   for j in range(12,0,-1):
    w=d*j/12
    dr.ellipse(((x+24-w)*10,(z+18-w)*10,(x+24+w)*10,(z+18+w)*10),int(255*(1-j/13)**2))
  channels.append(ch.filter(ImageFilter.GaussianBlur(2)).point(lambda v:min(255,v*2)))
 (src/(tag+'.light')).write_bytes(Image.merge('RGB',channels).tobytes())
def export():
 photo(storeid)
 data=dict(rooms=rooms,marks=marks,boxes=bounds,route=route,frames=frames,checks=checks,items=items,meshes=[])
 with open(src/(storeid+'.bin'),'wb') as f:
  for n,geo in groups.items():
   v,idx=np.unique(np.concatenate(geo).round(5),axis=0,return_inverse=True)
   assert np.isfinite(v).all()
   data['meshes'].append([n,len(v),len(idx)])
   v.astype('<f4').tofile(f);idx.astype('<i4').tofile(f)
 (src/(storeid+'.json')).write_text(json.dumps(data,ensure_ascii=False),encoding='utf8')
 print(storeid,len(marks),len(groups),sum(m[2] for m in data['meshes'])//3)
def base(white):
 slab('Water',0,-.83,70,100,.1,240,'174158',0 if white else 2)
 for j,(_,x,z,w,d) in enumerate(rooms):
  g='R'+str(j+1);L=x-w/2;T=z-d/2
  if white:
   slab(g,x,-.28,z,w,.56,d,'9eacb4' if j!=5 else 'cabda0')
   for a in [-1,1]:
    slab(g,x+a*(w/2+1.18),.39,z,2.21 if j!=6 else 1,1.88 if a<0 else .97,d,'475569')
    for b in [-1,1]:slab(g,x+a*(w/2-.22),.54,z+b*(d/2-.22),.53,1.1,.53,'6e8187')
  u,v,D=links[j]
  if white:slab(g,u,-.34,v,4,.68,D,'c8b797')
  if white and j<5:
   for a in [-1,1]:slab(g,u+a*2.5,1.52,T,.77,3.04,.68,'956245')
   slab(g,u,3.02,T,6,.36,.7,'774d42')
begin('Whitebox')
base(True)
slab('R6',-3,.94,14,1.83,1.88,3,'ab4e37')
slab('R6',-3,2.05,14,2.19,.43,3.44,'343f52')
slab('R7',-9.7,1.69,-1,2.64,3.4,3.13,'ac8456')
for a in [-1,1]:slab('R7',a*2.35,1.74,-10.21,.43,3.48,.41,'ad4534')
slab('R7',0,3.56,-10.21,6.73,.44,.66,'993428')
export()
if 'dress' in sys.argv:exec((src/'dress.py').read_text(encoding='utf-8-sig'))

