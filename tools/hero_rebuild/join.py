from lib import *; from scipy import ndimage as nd
S=2048; Q=np.load('m2.npz'); full=Q['ok']; part=Q['part']; NM=list(Q['names']); GR={'a':['hair'],'b':['face','skin','hand','thumb'],'c':['torso','lining','sleeve'],'d':['leg','boot','belt','buckle','strap','cowl','tail1','tail2']}
I=np.zeros((S,S,3))
for g,l in GR.items(): I[full&np.isin(part,[NM.index(q) for q in l])]=srgb2lin(np.load('o_%s.npy'%g).astype(float))
r=lambda a:a.reshape(1024,2,1024,2,*a.shape[2:]).mean((1,3)); w=r(full.astype(float)); c=lin2srgb(r(I)/np.maximum(w,1e-9)[...,None]); j=nd.distance_transform_edt(w<=0,return_distances=False,return_indices=True); tex=c[j[0],j[1]]
np.save('tex.npy',tex.astype('f4')); Image.fromarray((tex*255+.5).astype('u1')).save('r/tex.png')
