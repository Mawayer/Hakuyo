begin('TideCave')
base(False)
# Rock shelves are deepest on the north and west sides. Shorten the foreground.
for j in range(3):
 start('Reef'+str(j),'Shore')
 for k in range(6):
  a=k*1.256
  x,z=(cos(a)*1.08,sin(a)*.85) if k else (0,0)
  y=R(1.17,3.21) if k else 3.6
  w=R(1.04,1.68) if k else 2.09
  poly(x,-1,z,w*1.2,w,y+.39,2,7,.95,.12)
  poly(x+.12,y-.61,z,w*1.14,w*.95,.52,3,7,.76,-.084)
  poly(x+.04,y-.09,z,w*.84,w*.73,.14,3 if k%2 else 2,7,.9)
  if k%2:poly(x+.06,y-.026,z,w*.66,w*.61,.087,8,6,.74)
start('FlutedBell','Salvage')
# Japanese bonsho body, lipped mouth, boss rows, bronze striking discs
profile=[(0,1.21),(.105,1.26),(.23,1.23),(.29,1.14),(.99,1.02),(1.74,.98),(2.18,.92),(2.43,.78),(2.59,.52),(2.64,.28)]
for j,((y,w),(Y,W)) in enumerate(zip(profile,profile[1:])):
 pole((0,y,0),(0,Y,0),w,10 if j not in [0,1,2] else 3,W,12)
for y,w in [(.39,1.16),(.51,1.14),(1.43,1.043),(2.11,.97)]:
 pole((0,y,0),(0,y+.055,0),w,3,w-.008,12)
for j in range(8):
 a=j*pi/4
 beam([1.12*cos(a),.36,1.12*sin(a)],[.94*cos(a),2.16,.94*sin(a)],.066,3)
 if j%2:
  for k in range(3):
   t=a+k*.17+.21
   for y in [1.64,1.91]:
    p=A([cos(t),0,sin(t)])
    pole(p*.94+U*y,p*1.054+U*y,.079,12,.053,4)
for a in [0,pi/2,pi,pi*1.5]:
 p=A([cos(a),0,sin(a)])
 pole(p*1.02+U,p*1.113+U,.32,3,.31,10)
 pole(p*1.111+U,p*1.15+U,.212,1,.2,10)
 pole(p*1.15+U,p*1.2+U,.127,12,.12,8)
for j in range(7):
 a=pi*j/7;b=pi*(j+1)/7
 beam([.32*cos(a),2.62+.41*sin(a),0],[.32*cos(b),2.62+.41*sin(b),0],.153,3)
start('Belfry','Festival')
for a in [-1,1]:
 x=a*1.92
 box((x,2.02,0),(.37,4.7,.41),8)
 box((x,.28,0),(.83,.65,.89),12)
 for y in [.67,3.32,4.04]:box((x,y,0),(.49,.14,.57),10)
 for b in [-1,1]:beam((x,.25,b*1.29),(x,1.79,0),.165,8)
 beam((x,3,0),(a*.99,4.08,0),.236,9)
box((0,3.92,0),(4.97,.34,.49),8)
box((0,4.26,0),(5.2,.21,.89),1)
for a in [-1,1]:
 beam((0,4.45,0),(a*2.84,4.76,0),.43,4)
 beam((0,4.44,.34),(a*2.84,4.75,.34),.118,3)
 pole((a*.26,3.54,0),(a*.26,4,0),.049,10)
 lamp(a*1.92,2.68,.41,15)
start('Sluice','Joinery')
for a in [-1,1]:
 x=a*2.7
 for z in [-.4,.4]:
  box((x,1.97,z),(.37,4.16,.34),1)
  for y in [.28,2.76,3.95]:box((x,y,z),(.48,.18,.46),6)
  beam((x,2.2,z),(a*1.76,3.58,z),.183,0)
 box((x,.21,0),(.84,.5,1.53),12)
 for i in range(8):
  t=i*pi/4
  beam((x,1.91,.68),(x+.63*cos(t),1.91+.63*sin(t),.68),.096,2)
  beam((x+.65*cos(t),1.91+.65*sin(t),.68),(x+.65*cos(t+.785),1.91+.65*sin(t+.785),.68),.139,1)
 disc(x,1.91,.73,.14,3)
box((0,3.81,0),(6.7,.32,1.46),0)
box((0,4.06,0),(7,.24,1.66),5)
for j in range(-5,6):box((j*.395,3.45,0),(.34,.72,1.03),1 if j%2 else 2)
start('PaperLight','Festival')
box((0,.035,0),(.59,.076,.59),8)
box((0,.35,0),(.397,.56,.397),15)
for a in [-.208,.208]:
 for b in [-.208,.208]:box((a,.34,b),(.041,.58,.041),8)
box((0,.648,0),(.51,.058,.51),3)
start('OldPillar','Festival')
poly(0,-.71,0,1.43,1.43,1.11,12,8,.87)
poly(0,.4,0,.93,.93,1.77,12,8,.8)
for y in [.43,.66,1.81]:poly(0,y,0,1.03,1.03,.109,5,8,.94)
poly(-.072,2.09,.036,.88,.83,.28,12,6,.61,.12)
start('RopeAndPapers','Festival')
def rope(t):return [t*.58,3.03+.03*t*t,.39]
for j in range(-4,4):
 beam(rope(j),rope(j+1),.099,10)
 if j%2==0:
  for a in range(4):box(A(rope(j))+[.115*(a%2),-.123*a-.099,0],(.186,.145,.028),11)
def lantern(g,x,z,y=-.735,s=1):
 put(g,'PaperLight',x,z,y,0,s)
 lights.append((x,z,s*2.64,0))
def crystal(g,x,z,h):
 lights.append((x,z,h*2.63,1))
 for k in range(6):
  a=1.257*k;w=R(.109,.229)*h
  X=x+(cos(a)*.41*h if k else 0);Z=z+(sin(a)*.41*h if k else 0)
  B=A([X,-.74,Z]);D=A([cos(a)*.24,R(.46,1.21) if k else 1.61,sin(a)*.24])*h
  T=B+D;E=T+D*.32
  start('_','Shore')
  for j in range(5):
   def side(u):return w*A([cos(1.257*u),0,sin(1.257*u)])
   p=side(j);q=side(j+1)
   face([B+p,B+q,T+q,T+p],2,B,[.31,.39,1,1])
   face([T+p,T+q,E],2,B,[.93,.94,1.32])
  ink(g,r.choice(['31b9d9','54f2dd','6cdde6']),3,True)
def bell(g,x,z,s,t,y=0):
 put(g,'Belfry',x,z,y,t,s)
 put(g,'FlutedBell',x,z,y+.69*s,t,s)
 # jagged seam of old bell metal
 p=A([[.78,.01,.97],[.75,.4,.88],[.54,.69,.96],[.72,1.03,.8],[.51,1.35,.91],[.68,1.76,.73],[.51,1.98,.82]])
 p=(p+U*.69)@rot(t).T*s+[x,y,z]
 start('_','Shore')
 for a,b in zip(p,p[1:]):beam(a,b,.046*s,2)
 ink(g,'ffc481',4)
def flooring(g,x,z,w,d,u,v,col):
 for j in range(u):
  for k in range(v):
   X=x+(j+.5-u/2)*w/u;Z=z+(k+.5-v/2)*d/v
   W=w/u*.5;D=d/v*.5
   start('_','Shore')
   pts=[[X+a*(W-.008),0,Z+b*(D-.008)] for a,b in [(-1,-1),(1,-1),(1,1),(-1,1)]]
   value=R(.92,1.04)
   face(pts,3,[X,-1,Z],value)
   for m in range(4):
    p=A(pts[m]);q=A(pts[m-1])
    face([p,q,q+[0,-.077,0],p+[0,-.077,0]],4,[X,-1,Z],.54)
   ink(g,col,1)
   if r.random()<.29:
    start('_','Shore')
    a=A([X-W,.003,Z+D*R(-.55,.62)])
    for l in range(3):
     b=a+[W*R(.25,.48),0,D*R(-.35,.35)]
     face([a,b,b+[0,0,.016],a+[0,0,.024]],2,[X,-1,Z])
     a=b
    ink(g,'424453',1)
 slab(g,x,-.414,z,w-.006,.74,d-.006,'313442',1)
def inlay(g,x,z,w,d,c):
 start('_','Shore')
 ring(x,.009,z,w,d,2,48)
 ink(g,c,1)
def side(g,x,z,s):
 put(g,'OldPillar',x,z,-.35,0,s,'b6c4ce')
 lantern(g,x,z,-.35+s*2.35,.81*s)
def foamed(g,x,z,w):
 start('_','Shore')
 for j in range(3):
  a=R(0,6.28)
  ring(x,-.764,z,w+j*.13,.044,3,12,a,a+R(.56,2.16))
 ink(g,'8cd5d5',4)
for j,(_,x,z,w,d) in enumerate(rooms):
 g='R'+str(j+1)
 l=x-w/2;h=x+w/2;T=z-d/2;B=z+d/2
 flooring(g,x,z,w,d,w//2,d//2,['918980','78848a','728795','77778a','847779','948778','767789'][j])
 X,Z,D=links[j]
 flooring(g,X,Z,4,D,2,int(D/2),'918270')
 for a in [-1,1]:
  edge=x+a*w/2
  for k in range(d//2+2):
   b=T-1+2*k
   setback=R(3.82,5.26) if j!=6 else R(6.2,8)
   height=R(.84,1.54) if a==-1 else R(.36,.79)
   put(g,'Reef'+str(k%3),edge+a*setback,b,-.33,k*67,[1.57,height,1.33])
  for k in range(3):
   b=T+d*(k+.53)/3
   u=edge+a*R(1.46,1.82)
   if (j,k)!=(6,1) and (j!=5 or a>0):
    crystal(g,u,b,R(.81,1.48))
    foamed(g,u,b,.59)
   lantern(g,edge+a*R(.54,1.21),b+1.24)
  if j!=6:
   for k in range(4):
    b=T+1.08+k*(d-2.16)/3
    side(g,edge+a*.57,b,.78 if a<0 else .48)
  for k in range(2):
   u=X+a*R(4.54,5.18);b=Z+(k-.5)*D*.54
   if j<4:put(g,'Reef0',u,b,-.46,k*68,[1.08,1.05 if a==-1 else .63,.89])
   elif j==4:put(g,'Reef0',X+a*3.85,b-.29,-.54,k*68,[.71,.59,.84])
   else:put(g,'Reef0',X+a*7.53,b,-.48,k*68,[.77,.65,.63])
   lantern(g,X+a*2.39,b)
 for sgn,edge in [(-1,T),(1,B)]:
  gap=X if sgn<0 else (joins[j-1] if j else 0)
  for u in np.arange(l-.51,h+1.31,2.71):
   if abs(u-gap)<4.61 or j==4 and sgn<0 or j==5 or j==6:continue
   put(g,'Reef1',u,edge+sgn*3.04,-.28,R(0,360),[1.16,R(.78,1.35) if sgn<0 else .41,1.19])
 for a in [-1,1]:
  for i in range(3):
   u=x+a*(w/2-.67)
   start('_','Shore')
   box([u,.009,z+(i-1)*d*.28],[.087,.012,d*.252],2)
   ink(g,'af9b70',1)
 if j<5:
  for a in [-1,1]:
   put(g,'OldPillar',X+a*2.96,T-1.46,-.62,0,[1,1.37,1])
   lantern(g,X+a*2.96,T-1.46,2.63)
 if j in [1,4]:
  put(g,'Sluice',X,T-.56,0)
  put(g,'RopeAndPapers',X,T-.56,0)
 if j==0:
  # Inlaid fan waves on the quay
  for basez in [z-6,z+6]:
   start('_','Shore')
   for a in range(-4,5):
    for w0 in [.44,.61,.79]:
     ring(x+a*1.6,.009,basez,w0,.047,14,13,pi,2*pi)
   ink(g,'c7b590',1)
  for i in range(5):
   put(g,'BrokenKeel',l-1.24,T+1.66+i*2.34,-.31,90,.83)
  for u,b in [(l-1,T+1.96),(l-1.18,T+4),(l-1.32,T+6.3)]:
   put(g,'TeaCrate',u,b,-.22,13,.88)
  put(g,'MendingNet',l-1,T+4,-.26,92)
  put(g,'HarbourLight',l-1,T+3,-.26,5)
  for a in [-1,1]:put(g,'VotiveLantern',x+2.5*a,B+.25,-.5)
 if j==1:
  for b in [z-5,z+5]:
   for a in [-1,1]:
    slab(g,x+a*5.17,.006,b,5.48,.01,.51,'323849',1)
    for v in range(-9,10):slab(g,x+a*5.17+v*.28,.014,b,.084,.01,.55,'957964',1)
    for f in [-1,1]:slab(g,x+a*5.17,.013,b+f*.27,5.47,.012,.064,'bf9965',1)
  for a in [-1,1]:
   for u in range(4):put(g,'Column',X+a*(3.9+u*1.2),T-1,-.78,0,[.9, .62+.1*u,.84])
 if j==2:
  for a in [-1,1]:
   for b in range(-5,6):
    slab(g,x+a*6,.007,z+b*2,.87,.009,1.96,'455d6a',1)
    for q in [-1,1]:
     slab(g,x+a*6+.41*q,.014,z+b*2,.052,.01,1.95,'b7b196',1)
    start('_','Shore')
    for q in range(4):
     ring(x+a*6,.021,z+b*2-.72+.45*q,.245,.036,2,12,pi,2*pi)
    ink(g,'7fa6ad',1)
  for u in [-1,1]:
   for a in range(5):
    v=z+(a-2)*4
    put(g,'CinderFan',x+u*9.28,v,-.57,90,.95)
    if a%2==0:crystal(g,x+u*9.13,v,1.43)
 if j==3:
  start('_','Shore')
  for k in range(16):
   a=k*pi/8
   v=A([cos(a),0,sin(a)])
   c0=A([x,.014,z]);p=np.cross(U,v)*.17
   face([c0+v*3.61,c0+v*4+p,c0+v*4.52,c0+v*4-p],1,c0-U)
  ink(g,'cfab77',1)
  for a in [-1,1]:
   for k in range(12):
    lantern(g,x+a*(w/2+1.24+.56*sin(k*3)),T+.87+k*1.6,-.74,R(.71,1.12))
  for r0 in [3.38,3.54,7.41]:inlay(g,x,z,r0,.042,'b49a71')
 if j==4:
  for a in [-1,1]:
   slab(g,x+a*3.16,.006,z,.18,.009,19.9,'956b57',1)
   for l0 in [-1,1]:slab(g,x+a*3.16+l0*.146,.008,z,.038,.012,19.91,'dfb676',1)
   for k in range(5):inlay(g,x+a*3.16,z-8+k*4,.26,.055,'d0a465')
  for a in [-1,1]:
   bell(g,x+a*6.86,T-1.23,.77,-a*19,-.63)
  for s in [-1,1]:
   for k in range(4):put(g,'StoneLight',x+s*10.53,T+3+k*4,-.26)
 if j==5:
  for n in ['TideShrine','TideShrineRoof']:put(g,n,-5.8,14,0,90,.98)
  for i in [-1,1]:put(g,'StoneLight',-4.69,14+i*2.12,-.38)
  for w0 in [1.09,1.28]:inlay(g,0,13,w0,.062,'ddbf80')
  lights.append((0,13,4.15,1))
 if j==6:
  for a in [-1,1]:
   for b in [-1,1]:put(g,'OldPillar',a*7.94,z+b*7.94,-.17,0,[.60,.56,.60])
   for i in range(8):lantern(g,a*8.74,-9+i*2,-.74,.74)
  put(g,'SeaTorii',0,-10.34,-.26,0,.464)
  bell(g,-9.56,-1,1.12,90,-.37)
  start('_','Shore')
  for a in [-1,1]:
   for k in range(9):
    t=(k-4)*.46
    beam([t,1.76+t*a*.48,-10.05],[t+.46,1.76+(t+.46)*a*.48,-10.05],.053,3)
    box([t,1.76+t*a*.48,-10.05],[.113,.136,.105],3)
  ink('NorthChains','ae84e4',4)
  for r0 in [.67,.86]:inlay(g,-4.8,-1,r0,.054,'cfb381')
  for a in [-1,1]:
   for b in [-1,1]:
    start('_','Shore')
    for i in range(4):
     x0=a*(6.72+.31*i);b0=z+b*6.93
     beam([x0,.01,b0],[x0-a*.42,.01,b0+b*.42],.046,0)
    ink(g,'ac9363',1)
export()
begin('Modules')
crystal('CrystalFan',0,0,1)
for arr in groups['CrystalFan']:arr[:,1]+=.74
crack=A([[.78,.01,.97],[.75,.4,.88],[.54,.69,.96],[.72,1.03,.8],[.51,1.35,.91],[.68,1.76,.73],[.51,1.98,.82]])
start('_','Shore')
for a,b in zip(crack,crack[1:]):beam(a,b,.046,2)
ink('FlutedBell','ffc481',4)
for n in parts:
 if n=='_':continue
 put(n,n,0,0)
export()

