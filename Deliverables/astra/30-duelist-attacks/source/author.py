from pathlib import Path
import json,re,math,copy
root=Path(__file__).resolve().parents[1]
P=root/'preview'
src=(P/'baseline.cfg').read_text(encoding='utf-8-sig')
moves={}
for block in src.split('[move_twin_')[1:]:
 name=block.split(']')[0]
 rows=[json.loads(x.strip().rstrip(',').replace('Vector3(','[').replace(')',']')) for x in block.splitlines() if x.startswith('{')]
 moves[name]=[[x for x in rows if 'hand' in x],[x for x in rows if 'lfoot' in x]]
def pose(name,i,body,R=None,L=None):
 p=moves[name][0][i]
 tw,lean,dip,step,head=body
 p.update(twist=tw,lean=lean,drop=dip/1000,step=step/1000,head=head)
 for vals,h,d in [(R,'hand','blade'),(L,'lhand','face')]:
  if vals:p[h]=[x/1000 for x in vals[:3]];p[d]=[x/100 for x in vals[3:]]
def feet(n,rows):
 moves[n][1]=[dict(t=f/60,lfoot=[x*.001 for x in r[:3]],rfoot=[x*.001 for x in r[3:]]) for f,*r in rows]
def link(n,j,k):
 t=moves[j][0][0]['t']
 moves[j][0][0]=dict(copy.deepcopy(moves[n][0][k]),t=t)
# High draw. Weight moves from the right heel to the left instep.
pose('cut1',1,(-47,3,45,-26,7),[315,697,-54,79,57,-21],[-196,433,205,-46,-39,81])
pose('cut1',2,(16,18,79,37,-5),[103,490,345,-23,-31,91],[-279,467,-30,-91,3,-40])
pose('cut1',3,(39,22,101,49,-10),[36,350,278,-82,-43,35],[-254,564,-70,-90,26,-34])
pose('cut1',4,(38,12,74,8,-5),[218,497,155,64,17,73],[-298,363,-9,-91,-28,20])
feet('cut1',[(0,0,0,0,0,0,0),(4,-22,64,65,0,0,0),(8,-42,0,125,0,0,0),(12,-42,0,125,0,31,-30),(14,-20,38,65,0,15,-15),(16,0,0,0,0,0,0),(19.2,0,0,0,0,0,0)])
# Left horizontal return with the right blade high. Hold a low wide base.
link('cut1','cut2',4)
pose('cut2',1,(49,21,120,-6,-9),[220,535,140,55,34,75],[-318,363,-52,-94,-8,-27])
pose('cut2',2,(-17,16,98,31,4),[290,602,-25,85,37,-34],[-81,400,333,15,7,99])
pose('cut2',3,(-43,9,69,28,10),[256,572,-57,90,21,-38],[-40,466,291,81,12,56])
pose('cut2',4,(-36,20,116,0,3),[282,311,14,85,-40,25],[-200,538,172,-52,18,82])
feet('cut2',[(0,0,0,0,0,0,0),(4,0,0,0,45,46,15),(7,0,0,0,80,0,48),(11,0,0,0,80,0,48),(13,0,0,0,40,35,22),(15,0,0,0,0,0,0),(18,0,0,0,0,0,0)])
# Rising draw. Unfold through the knees then fan open.
link('cut2','cut3',4)
pose('cut3',1,(-49,25,142,-21,10),[259,293,-60,82,-43,-30],[-156,517,230,-31,18,93])
pose('cut3',2,(11,8,48,36,-4),[128,506,335,-15,33,93],[-272,386,18,-83,-43,35])
pose('cut3',3,(32,-4,14,16,-9),[101,702,239,-44,63,68],[-257,417,-53,-84,-27,-43])
pose('cut3',4,(-6,6,60,0,3),[328,638,2,89,44,-5],[-318,390,7,-90,-35,9])
feet('cut3',[(0,0,0,0,0,0,0),(4,-12,51,38,0,0,0),(8,-20,0,80,0,0,0),(12,-20,0,80,14,78,-48),(15,-12,35,49,0,30,-17),(17,0,0,0,0,0,0),(20.4,0,0,0,0,0,0)])
# Double-scissor finish. Open, plant, snap, keep the crossed shape before release.
link('cut3','cut4',4)
pose('cut4',1,(-18,17,121,-25,6),[312,663,-55,87,47,-16],[-318,352,48,-90,-33,9])
pose('cut4',2,(4,15,76,36,-2),[108,632,318,-46,-13,88],[-121,371,317,50,8,87])
pose('cut4',3,(9,21,104,45,-4),[24,598,337,-79,-15,60],[-60,351,306,76,9,64])
pose('cut4',4,(7,18,91,36,-4),[41,574,330,-77,-13,62],[-71,361,300,75,5,65])
feet('cut4',[(0,0,0,0,0,0,0),(6,0,0,0,26,98,58),(12,0,0,0,54,0,164),(20,0,0,0,54,0,164),(24,0,0,0,28,52,91),(27.6,0,0,0,0,0,0)])
# Separate the two recovery paths before returning to idle.
moves['cut4'][0].insert(-1,dict(moves['cut4'][0][-2],t=23/60))
pose('cut4',5,(-5,13,74,17,2),[199,592,234,17,24,95],[-208,389,228,-23,-17,95])
# Q. Feet brace. Alternate three different heights in phrases rather than ten identical pulses.
for p in moves['cross'][0]:
 f=round(p['t']*60)
 if f in (0,66):continue
 y,dip,lean,step,pitch=[(32,60,11,12,9),(-54,110,22,39,-12),(37,48,8,18,11),(-35,91,18,39,-6),(14,69,13,36,4)][min(4,max(0,(f-4)//10))]
 if f<=5:
  p.update(lean=19,twist=-34,drop=.092,step=-.012,head=6)
 elif f<=52:
  p.update(drop=dip*.001,lean=lean,step=step*.001,head=-p['twist']*.18,twist=p['twist']*1.1)
  for a,d in [('hand','blade'),('lhand','face')]:
   p[a][1]+=y/1000;p[d][1]+=pitch/100*(1 if p[a][2]>.2 else -.7)
 elif f<64:
  idx=[54,55,56,58,60,63].index(f)
  p.update(drop=[.115,.095,.068,.044,.056,.058][idx],lean=[24,20,11,4,9,12][idx],step=[.018,.03,.037,.029,.023,.017][idx])
  if f in [58,60]:
   p['hand'][1]+=.078;p['lhand'][1]-=.057;p['blade'][1]+=.27;p['face'][1]-=.23
# E. Heavy forward acceleration, hands clear the waist in opposition. A planted single cut on arrival.
for i in range(1,7):
 p=moves['rush'][0][i]
 p.update(lean=[14,27,24,26,23,28][i-1],drop=[.082,.101,.047,.091,.042,.112][i-1],step=[-.018,.023,.036,.033,.041,.039][i-1],twist=[-20,-27,-32,17,-33,-25][i-1],head=5)
 if i>1:
  sign=[1,1,-1,1,1][i-2]
  p['hand'][1]+=.049*sign;p['lhand'][1]-=.046*sign
  p['blade']=[.37,-.14+.26*sign,-.87];p['face']=[-.43,-.13-.22*sign,-.87]
link('rush','impact',-1)
pose('impact',1,(-49,24,130,20,8),[273,573,-102,74,37,-59],[-237,347,-15,-66,-26,-69])
pose('impact',2,(-41,9,71,9,8),[321,685,-14,82,51,21],[-212,401,122,-89,-39,26])
pose('impact',3,(13,19,74,68,-4),[98,498,367,-4,-9,99],[-279,495,-23,-92,21,-30])
pose('impact',4,(48,26,130,72,-10),[21,336,308,-88,-38,24],[-259,591,-38,-81,44,-33])
pose('impact',5,(39,20,105,63,-7),[52,364,307,-74,-28,52],[-266,553,-10,-88,34,-21])
# R. Tight compression, high and low blades trade places during the turn. Brake into a sinking pivot.
for i,(tw,lean,drop,r,l,ry,ly) in enumerate([
 (-36,17,90,364,559,-34,28),(-49,21,125,314,599,-29,24),(-28,10,74,418,590,-18,25),
 (-9,2,45,597,387,34,-26),(6,7,67,654,348,41,-34),(23,14,91,475,545,-9,19),
 (40,21,128,346,590,-34,41),(38,19,115,333,621,-38,47),(12,9,58,444,559,7,27)],1):
 p=moves['spin'][0][i]
 p.update(twist=tw,lean=lean,drop=drop/1000,head=-tw*.19)
 p['hand'][1]=r*.001;p['lhand'][1]=l*.001;p['blade'][1]=ry/100;p['face'][1]=ly/100
 p['lift']=0
 if i in [3,4,5,6]:p['hand'][0]+=.04;p['lhand'][0]-=.032
for f in moves['spin'][1]:
 if .2<f['t']<.51:f['lfoot'][1]=0
for n,(poses,legs) in moves.items():
 for p in poses:
  if p is poses[-1] or (p is poses[0] and n in ['cut1','spin','cross','rush']):p.update(step=0,head=0)
def fmt(v):
 if isinstance(v,list):return 'Vector3('+', '.join(fmt(x) for x in v)+')'
 if isinstance(v,str):return json.dumps(v)
 return str(round(v,8))
def rows(ks):
 return '[\n'+',\n'.join('{'+', '.join('"'+a+'": '+fmt(b) for a,b in k.items())+'}' for k in ks)+'\n]\n'
cfg='\n'.join('[move_twin_'+n+']\ngrip=1\nkeys='+rows(k)+'feet='+rows(l) for n,(k,l) in moves.items())
(P/'duelist.cfg').write_text(cfg)
(root/'clips'/'moves_patch.cfg').write_text(cfg)
