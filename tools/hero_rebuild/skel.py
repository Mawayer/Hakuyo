from lib import *
g=Glb('old.glb'); s=g.j['skins'][0]; ib=g.acc(s['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1); names=[g.j['nodes'][i]['name'] for i in s['joints']]
bind=np.linalg.inv(ib)
np.savez('skel.npz',ib=ib,bind=bind,names=names)
