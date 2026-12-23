from hero import *
meta=json.loads((base/'qa/poses.json').read_text())
assert meta['bones']==joints
A=np.fromfile(base/'qa/poses.bin','f').reshape(-1,24,4,3)*.01
frames=np.repeat(list(meta['clips']),list(meta['clips'].values()))
def cloud(side):
 # Godot's sampled pose matrices in the moving clavicle frame, expressed in rest metres
 bone=12 if side==1 else 20
 idx=np.where((pos[:,1]>.33)&(pos[:,1]<.999)&(side*pos[:,0]>-.08))[0]
 P=pos[idx]
 J=j[idx]
 W=w[idx]
 group=np.array(joints)[J[np.arange(len(J)),W.argmax(1)]]
 color=img[tuple((uv[idx,::-1]*1024).astype(int).clip(0,1023).T)]
 red=(color[:,0]*1.0>color[:,1]*1.75)&(color[:,0]>115)&(P[:,1]>.46)&(abs(P[:,0])<.145)
 hand=np.char.endswith(group,'Hand')
 head=np.char.startswith(group,'head')|(group=='Head')
 groups=np.select([red,head,hand],['silk','head','hand'],'coat')
 B=A[(np.char.startswith(frames,'knight'))|(frames=='shield_block')|(frames=='walk')|(frames=='run')|(frames=='idle_calm')]
 full=[]
 for start in range(0,len(B),64):
  M=B[start:start+64].copy()
  M[:,:,3]-=M[:,bone:bone+1,3].copy()
  M=M@np.linalg.inv(M[:,bone:bone+1,:3,:])
  loc=np.einsum('fnkij,ni,nk->fnj',M[:,J],np.c_[P,np.ones(len(P))].astype('f'),W,optimize=True)
  loc[:,:,0]*=side
  full.append(loc)
 return np.vstack(full),groups
if __name__=='__main__':
 for d in [1,-1]:
  Q,G=cloud(d)
  Q*=1000
  for tag in ['coat','silk','head','hand']:
   print(tag,d)
   X,Y,Z=Q[:,G==tag,:].transpose(2,0,1)
   for x0 in [120,140,160,180,200]:
    mask=(abs(X-x0)<10)&(abs(Z-8)<65)&(Y>560)
    if mask.any():
     yn=np.where(mask,Y,-1000).max(1); yn=yn[yn>0]
     print(x0,len(yn),'lo',round(Y[mask].min()),'top',np.percentile(yn,[0,25,50,90,100]).round())
  np.savez(base/'qa'/('cloud%d.npz'%d),Q=Q,G=G)
