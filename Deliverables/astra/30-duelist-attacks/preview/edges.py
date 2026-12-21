"""Both exposed edges vs full skinned mesh, plus exposed vs entire opposite sword. Mesh spaces in mm."""
from pathlib import Path
import sys
exec(Path('check.py').read_text(encoding='utf-8-sig').split('def report(')[0])
def clearance(p):
 G=V@p[21:]
 pair=[shape@p[o+4:o+7]+p[o+3] for o in [0,7]]
 out=[]
 for i,o in enumerate([0,7]):
  xf=p[o+4:o+7]
  assert np.max(np.abs(np.linalg.norm(xf,axis=1)-.496))<.0001
  def local(x):return (x-p[o+3])@xf.T*(1000/.496)
  body=local(G)
  opp=local(pair[1-i])
  out+=[test(body,tri,np.ones(len(tri),bool),exposed),test(opp,sidx,np.ones(len(sidx),bool),exposed)]
 out.append(min(min(x[:,1]) for x in pair)*1000)
 return out
def run(file,plan,target):
 buf=np.fromfile(file,'f').reshape(-1,117,3)
 out=['clip,frame,R_body,R_opposite,L_body,L_opposite,floor']
 for _,n,(cnt,sec) in json.loads(Path(plan).read_text()):
  frames=buf[:cnt];buf=buf[cnt:]
  M=np.array([clearance(p) for p in frames])
  print(n,M.min(0).round(2),[i*.5 for i in np.where(M.min(1)<.01)[0]][:25],flush=True)
  for i,x in enumerate(M):out.append(n+','+str(min(i/2,sec*60))+','+','.join('%.4f'%v for v in x))
 assert not len(buf)
 Path(target).write_text('\n'.join(out))
if __name__=='__main__':run(*sys.argv[1:])
