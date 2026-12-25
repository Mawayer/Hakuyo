"""The Dusk Coast's shape: heights, shoreline, roads and camps, in plan metres (x east, y north; in the game z = -y).

Taken word for word from Astra's island kit (pack 14, source/island.py), which also made the collision shapes in
region1/land.scn. Change a height here and the drawn ground leaves the ground he walks on.
"""
from math import cos, sin, hypot, radians
import numpy as np

packs=[
 ('1A','Roadside South',60,67,'MMM'),('1B','Cove Overlook',82,83,'MMM'),('1C','West Cliff Tent',24,94,'MMMM'),('1D','Lower Shrine Stairs',66,108,'MMM'),
 ('2A','West Pine Slope',51,154,'MMMC'),('2B','North Timber Clearing',95,181,'MMM'),('2C','East Pine Trail',134,153,'MMMC'),
 ('3A','West Menhirs',163,161,'MMMC'),('3B','Central Stone Circle',193,158,'MMCC'),('3C','South Cove Rim',182,131,'MMMC'),('3D','East Lantern Crossing',216,181,'MMMC'),
 ('4A','Upper Basalt Rim',227,152,'MMMC'),('4B','Mid Terrace Steps',255,141,'MMSss'),('4C','Lower Sea Stairs',249,114,'MMMCC'),('4D','NE Headland',281,176,'EMMM')]
warps=[(115,28),(99,148),(258,91)]
route=[(43.6,26),(51,28),(63,29),(76,31),(80,32),(74,42),(67,51),(60,67),(58,78),(60,93),(66,108),(92,111),(92,116),(92,144),(102,145),(118,151),(134,153),(149,156),(163,161),(175,158),(193,158),(211,157),(227,152),(235,148),(249,148),(249,141),(249,136),(249,114),(249,98),(251,94),(255,94)]
regions=['Shipwreck','Village','Meadow','Shrine','Forest','Plateau','Terraces','SeaGate']
stops=[0,4,8,13,16,20,24,29]
branches=[
 [(80,32),(104,32),(115,28)],[(94,33),(99,42),(106,46)],[(71,36),(72,21),(78,15)],
 [(63,29),(63,43),(85,54),(104,57),(104,64),(106,68)],
 [(58,78),(63,80),(82,83)],[(60,93),(43,90),(24,94)],
 [(92,144),(80,144),(68,150),(51,154),(35,155)],[(51,154),(63,170),(95,181),(115,175),(134,153)],
 [(193,158),(182,131)],[(193,158),(205,167),(216,181),(227,152)],
 [(248,148),(256,161),(268,166),(281,176),(284,194),(290,203)],
 [(251,94),(249,86),(249,77)]]
shore=[(13,62),(8,39),(15,22),(24,11),(46,5),(76,2),(98,6),(113,13),(128,23),(127,34),(119,39),(116,46),(107,48),(101,46),(101,51),(112,54),(116,61),(116,69),(110,79),(105,88),(107,106),(124,116),(150,121),(167,116),(191,117),(207,125),(220,119),(230,110),(232,95),(237,85),(243,81),(257,80),(269,84),(283,88),(293,94),(298,107),(288,139),(299,158),(297,180),(298,206),(287,220),(269,207),(246,199),(224,201),(194,191),(164,187),(133,190),(110,198),(88,199),(60,187),(44,180),(28,169),(24,154),(18,133),(6,117),(9,87)]
def seg(x,y,p,q):
 a,b=p;c,d=q;u=c-a;v=d-b;t=np.clip(((x-a)*u+(y-b)*v)/(u*u+v*v),0,1)
 return np.hypot(x-a-u*t,y-b-v*t)
def pathdist(x,y,pts):
 return np.minimum.reduce([seg(x,y,p,q) for p,q in zip(pts,pts[1:])])
def ramp(t):return np.clip(t,0,1)
def ease(t):
 t=ramp(t);return t*t*(3-2*t)
def grade(x,y):
 # two five-metre flights on the shrine hill, a high plateau and three basalt stairs
 south=1.5-.6*ease((68-x)/18)*ease((49-y)/21)+3*ease((y-46)/60)
 height=south+(4*ramp((y-116)/9)+4*ramp((y-129)/9))*(1-ease((x-114)/40))+ease((x-114)/40)*8*ramp((y-108)/12)
 steep=ease((np.abs(x-92)-4)/5)
 height+=steep*(1-ease((x-110)/27))*4*(ramp((y-119)/2)+ramp((y-132)/2)-ramp((y-116)/9)-ramp((y-129)/9))
 east=12.5-4*ramp((x-236+7*ease((141-y)/15))/10)*ramp((166-y)/10)-3.5*ramp((133-y)/11)-3.5*ramp((106-y)/8)
 east+=ease((np.abs(x-249)-4)/5)*(3.5*(ramp((133-y)/11)-ramp((128-y)/2))+3.5*(ramp((106-y)/8)-ramp((103-y)/2)))
 return height*(1-ease((x-198)/28))+east*ease((x-198)/28)
def grid(x,y):
 inside=np.zeros_like(x,dtype=bool)
 for (a,b),(c,d) in zip(shore,shore[1:]+shore[:1]):
  if d!=b:inside^=((y>b)!=(y>d))&(x<((c-a)*(y-b)/(d-b)+a))
 D=pathdist(x,y,shore+[shore[0]])*np.where(inside,1,-1)
 D+=.67*np.sin(x*.4+y*.3)+.4*np.sin(y*.96-x*.23)
 beach=np.maximum(ease((79-x)/12)*ease((52-y)/12),ease((x-78)/15)*ease((y-47)/12)*ease((133-x)/18)*ease((110-y)/20))
 H=grade(x,y)
 noise=.23*np.sin(x*.29+.19*y)+.18*np.cos(.4*y)+.26*np.sin(x*.128-.1*y)
 main=pathdist(x,y,route);side=np.minimum.reduce([pathdist(x,y,b) for b in branches])
 clear=np.minimum.reduce([np.hypot(x-u,y-v) for _,_,u,v,_ in packs])
 floor=ramp((D+1)/(3+7*beach))
 H=H*(1-beach*ease((17-D)/11))+.85*beach*ease((17-D)/11)
 h=H+(noise+1.4*ease((x-10)/18)*ease((30-D)/12))*ease((np.minimum(main,side)-4)/6)*ease((clear-9)/4)*ease((y-48)/17)*ease((y-105)/21)*(1-ease((x-215)/19))
 h=h*(1-ramp((x-232)/4))+H*ramp((x-232)/4)
 h=-.24+(h+.24)*floor
 h=np.where(D<0,-.24,h)
 # broad low beach peninsula, flat stone landing and the cove cut-off
 h+=ease((x-96)/5)*ease((150-x)/12)*ease((y-67)/7)*ease((86-y)/6)*floor*4.5
 # Shore pocket behind the tidal break
 h=np.where((x>=237)&(x<=268)&(y>=82)&(y<=98),1.5,h)
 return h,D,beach,main,side,clear
X,Y=np.meshgrid(np.arange(-4,305,dtype=float),np.arange(-4,225,dtype=float))
H,D,beach,road,trail,clears=grid(X,Y)
def h(x,y):
 i=int(x+4);j=int(y+4);u=x+4-i;v=y+4-j
 a,b=H[j,i:i+2];c,d=H[j+1,i:i+2]
 return float(a+(b-a)*u+(c-a)*v+(d-b-c+a)*max(0,u+v-1))
