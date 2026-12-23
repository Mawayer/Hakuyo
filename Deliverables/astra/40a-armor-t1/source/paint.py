from hero import *
from PIL import ImageColor
m=np.load(base/'qa/map.npy')
ok=m[:,:,0]>0
v=m[ok]; x,y,z=v[:,1:4].T*1000
r,h,b=img[ok].T.astype('f')
a=abs(x);front=z>0
wt=v[:,4:]
arm=wt[:,[13,14,15,21,22,23]].sum(1)>.49
scarf=((r>h*1.67)&(h<105)&(r>b*1.62)&(y>460)&(a<153)&(r>117))|((r>h*1.45)&(y>673)&(r>b*1.55))
skin=(r>b*1.18)&(r>174)&(h>111)&(b>94)&(a>188)&(y<485)
boots=(y<112)|((y<122)&(r>b))
armor=~boots&(y<708)&~scarf&~skin&~((a>182)&(y<428)&(r>b))&~((y<455)&(a>227)&(r>h*1.11)&(b>68))
body=armor&~arm&(y>321)
leg=armor&(y<=321)
sleeve=arm&armor
rng=np.random.default_rng(411)
shade=np.where(b>r, b/84,np.where(b<123,r/128,h/230)).clip(.69,1.09)
shade=np.where((h>80)&(b<146)&(r>h*1.21),1,shade)
t= (685-y)*.88+(a-120)*.475
th=np.arctan2(x,z)
phi=np.arctan2(abs(x),abs(z))
u=x*np.sign(z)
C=lambda c:np.array(ImageColor.getrgb('#'+c))
iron='869094'; steel='b9beba';edge='392a28';hide='8e5232';tan='be8150';raw='dfb881';blue='385068';dark='212937';linen='dacba6'
def fill(sel,c):
 out[sel]=C(c)
def line(sel,d,rows):
 for rad,col in rows:fill(sel&(abs(d)<rad),col)
def dot(sel,u,v,r=5):
 d=np.hypot(u,v)
 fill(sel&(d<r+1.8),'362525')
 fill(sel&(d<r),'777370')
 fill(sel&(d<r-.8)&(v>-.8),steel)
def buckle(sel,u,v):
 d=np.maximum.reduce([abs(u)-26,abs(v)-18,(abs(u)+abs(v)-38)*.7])
 line(sel,np.maximum(d,0),[(4,edge),(1,iron)])
 fill(sel&(d<-1)&(v>0),steel)
 fill(sel&(d<-6),edge)
 fill(sel&(d<-8),hide)
 fill(sel&(abs(v)<2.5)&(u>2)&(d<-2),steel)
def save(mask,name):
 data=np.zeros((1024,1024,4),'uint8')
 data[ok]=np.c_[rgb,mask*255]
 data[data[:,:,3]==0]=0
 # pad outward into unused atlas space only
 for i in range(5):
  free=~ok&(data[:,:,3]==0)
  for axis,dr in [(1,1),(1,-1),(0,-1),(0,1)]:
   src=np.roll(data,dr,axis)
   take=free&(src[:,:,3]>0)
   data[take]=src[take];free[take]=False
 Image.fromarray(data).save(base/'items'/(name+'.png'))
 return data
for guard,name in [(True,'guardian'),(False,'duelist')]:
 out=np.zeros((len(a),3))
 fill(armor,'3a4555' if guard else '354f68')
 fill(leg,'2a3140' if guard else '28354a')
 # Breeches and knee guards
 ln=a-98
 knee=np.maximum.reduce([abs(ln)*.86-38,abs(y-221)-37,(abs(ln)+abs(y-219)-58)*.7])
 if guard:
  line(leg,y-219,[(17,edge),(12,'76402c'),(8,'915532')])
  knee=np.maximum(knee,.75*abs(ln)-.57*(y-185)-11)
  for k,c in [(4,edge),(0,hide),(-6,'595d60'),(-11,iron)]:
   fill(leg&(z>0)&(knee<k),c)
  fill(leg&(z>0)&(knee<-11)&(ln<-5),'69727b')
  fill(leg&(z>0)&(knee<-11)&(abs(ln)<3),'afb4b0')
  dot(leg&(z>0),abs(ln)-26,y-232,4)
 else:
  line(leg,y-157+.36*ln,[(11,dark),(8,'73533a'),(5,'ae885f')])
  line(leg,y-182-.38*ln,[(11,dark),(9,hide),(6,'b07748')])
 # gaiters and soles
 fill(boots,'70412d' if guard else '69402c')
 foot=a-113+.19*(y-60)
 if guard:
  fill(boots&(z>8)&(abs(foot)<32)&(y>35),edge)
  fill(boots&(z>9)&(abs(foot)<27)&(y>36),'626a71')
  fill(boots&(z>9)&(abs(foot)<20)&(y>36),iron)
  fill(boots&(z>18)&(abs(foot)<4)&(y>36),steel)
  line(boots,y-102,[(14,edge),(10,'9c633c'),(5,tan)])
  line(boots,y-52+.12*foot,[(9,edge),(6,hide)])
  dot(boots&(z>18),foot-11,y-52)
  fill(boots&(z>63),edge);fill(boots&(z>69),'656f79')
  fill(boots&(z>74)&(y>30),iron)
 else:
  fill(boots&(y>44),'393442')
  for yy,sg in [(79,1),(77,-1)]:
   line(boots,y-yy+sg*foot*.45,[(10,edge),(7,'ad8059'),(4,'cea56c')])
  line(boots,y-105,[(11,edge),(7,hide)])
  line(boots&(y<46),z-65,[(9,edge),(6,tan)])
  dot(boots&(z>0),foot-18,y-101,5)
 fill(boots&(y<14),'362929');fill(boots&(y<7),'211d21')
 # sleeves
 fill(sleeve,'576272' if guard else '4d6880')
 if guard:
  for yy in [73,103]:
   line(sleeve,t-yy,[(18,edge),(14,'71402c'),(11,'955435')])
  fill(sleeve&(t<62),'5c372c')
  line(sleeve,t-154,[(10,edge),(6,tan)])
  fill(sleeve&(t>164),edge)
  fill(sleeve&(t>172),'616872')
  fill(sleeve&(t>175)&(abs(z)>33),iron)
  line(sleeve,t-197,[(9,edge),(6,hide)])
  dot(sleeve&(abs(z)>32),a-218,t-197)
  line(sleeve,t-242,[(15,edge),(11,hide),(6,tan)])
  fill(sleeve&(t>255),edge)
 else:
  line(sleeve,t-70,[(14,dark),(9,'925536'),(6,tan)])
  line(sleeve,t-145,[(6,dark),(3,linen)])
  fill(sleeve&(t>155),'69412d')
  for k in [170,198,226]:
   line(sleeve,t-k+z*.37,[(10,edge),(7,'aa7148'),(4,'be895c')])
  line(sleeve,t-250,[(11,dark),(7,linen)])
 # full outfit
 if guard:
  fill(body,'613727')
  # overlapping, bevelled lames
  level=y-.32*np.minimum(a,108)
  for base_y,col in [(415,'78422b'),(456,'8e5131'),(500,'9d5933'),(544,'aa6439'),(590,'77422c')]:
   fill(body&(level>base_y),col)
   line(body,level-base_y,[(6,'442a24'),(2,'c18a5b')])
   dot(body,a-81,level-base_y-14,5)
  d=abs(a-104)
  line(body,d,[(13,edge),(8,'5d382a'),(5,hide)])
  # half skirt split into five leather panels, iron edging
  skirt=body&(y<430)
  panel=(phi+.22)%.44-.22
  fill(skirt,'805038')
  fill(skirt&(abs(panel)>.174),'432c27')
  fill(skirt&(abs(panel)<.139),'985832')
  line(skirt,y-344-.06*a,[(11,edge),(7,'63686b'),(3,iron)])
  dot(skirt,panel*144,y-368-.06*a)
  # diagonal baldric
  d=(y-540)-u*.96
  line(body&(y>425),d,[(27,edge),(21,tan),(17,'6a3a26')])
  fill(body&(abs(abs(d)-14)<1.6)&(y%10<6)&(y>425),raw)
  # forged iron keeper
  line(body&(abs(d)<24),u+.53*d-19,[(11,edge),(8,iron),(4,steel)])
  line(body,y-438,[(27,edge),(21,'ad7043'),(18,'543429')])
  dot(body,a-65,y-438)
  buckle(body&front,x,y-438)
 else:
  # wrap tunic, contrasting underfold and woven facing
  fill(body,'385671')
  fill(body&front&(y-495>1.17*x),'293b52')
  line(body&front&(y>537),y-532-abs(x)*1.05,[(25,dark),(17,linen),(8,'ac9270')])
  d=y-512-1.08*x
  line(body&front&(y>430),d,[(22,dark),(15,'c7b48f'),(10,linen)])
  line(body&~front,y-565-a*.45,[(9,dark),(5,'b3936b')])
  line(body&~front,y-583-a*.45,[(4,dark),(2,linen)])
  # short light skirt with side vents
  line(body,y-339-a*.05,[(11,dark),(6,'b89a73'),(3,linen)])
  line(body&(y<433),abs(z),[(20,dark),(13,'a4784a'),(8,linen)])
  # leather sword belt & rawhide knot on one hip
  line(body,y-440-.07*x,[(29,dark),(23,'7b432c'),(17,'9e5b35')])
  line(body,y-437+.09*x,[(10,edge),(6,tan),(3,raw)])
  for side in [1,-1]:
   line(body&front&(y<440)&(y>367+side*15),x-51+side*(436-y)*.35,[(10,edge),(7,'ae6c40'),(4,raw)])
  dot(body&front,x-51,y-435,12)
 # original sculpt shading, worn edges & leather tooth
 grain=rng.normal(0,3,len(a))+1.9*np.sin(y*1.2+z*.3)
 rgb=(out*shade[:,None]+grain[:,None]).clip(0,255).astype('uint8')
 layer=save(armor,name+'_armor')
 shoe=save(boots,name+'_boots')
 shoe[layer[:,:,3]>0]=0
 Image.fromarray(shoe).save(base/'items'/(name+'_boots.png'))
 assert not ((layer[:,:,3]>0)&(shoe[:,:,3]>0)&ok).any()
 tex=img.copy()
 for patch in [layer,shoe]:
  sel=patch[:,:,3]>0;tex[sel]=patch[:,:,:3][sel]
 p=np.load(base/'qa/ortho.npy')
 o=tex[tuple((p[:,:,[2,1]]*1024).astype(int).clip(0,1023).transpose(2,0,1))]
 o[p[:,:,0]==0]=[42,51,63]
 Image.fromarray(o).save(base/'qa'/(name+'.png'))
 Image.fromarray(tex).save(base/'qa'/(name+'_full.png'))
