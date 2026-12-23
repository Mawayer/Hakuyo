from fit import *
def test(d,q,verbose=True):
 Q=q['Q'];G=q['G']
 mask=(np.char.startswith(frames,'knight'))|(frames=='shield_block')|(frames=='walk')|(frames=='run')|(frames=='idle_calm')
 ft=frames[mask]
 M=A[mask];bi=12 if d==1 else 20
 arm=((np.einsum('ncj,c->nj',M[:,bi+1],np.r_[bind[bi+2,:3,3],1])-M[:,bi,3])[:,None,:]@np.linalg.inv(M[:,bi,:3,:]))[:,0,:]*1000
 dy=arm[:,1]-bind[bi+1,1,3]*1000
 ok=((abs(Q[:,:,0]-175)<100)&(abs(Q[:,:,1]-680)<134)&(abs(Q[:,:,2])<129)).any(0)
 Q=Q[:,ok,:];G=G[ok]
 x,y,z=Q.transpose(2,0,1)
 reach=np.clip((dy+75)/90,0.,1.)[:,None]
 high=np.clip((dy-10)/80,0.,1.)[:,None]
 t=.30*reach+high*1.08
 Y=(y-677)*np.cos(t)-(z-8)*np.sin(t)+677
 Z=(z-8)*np.cos(t)+(y-677)*np.sin(t)
 ang=reach*.48
 X=(x-144)*np.cos(ang)+(Y-711)*np.sin(ang)+144
 Y=(Y-711)*np.cos(ang)-(x-144)*np.sin(ang)+711
 x=X
 H=Y-(735-.17*(x-142)-.0044*(x-146)**2-.006*Z**2)
 within=(x>=145)&(x<=217)&(abs(Z)<55)&(abs(Z)+abs(x-181)<78)
 for tag in ['head','silk','hand','coat']:
  dis=np.maximum.reduce([145-x,x-217,abs(Z)-55,(abs(Z)+abs(x-181)-78)*.7,H,-62-H])
  near=dis[:,G==tag].min(1,initial=100)
  print(d,tag,round(near.min(),1),'hits',sum(near<=0),'gap>5',sum(near>5))
  if tag=='coat':
   for k in dict.fromkeys(ft):
    hit=(ft==k)[:,None]&within&(G==tag)&(H>-62)
    if hit.any():
     i,jj=np.unravel_index(np.argmax(np.where(hit,H,-1000)),H.shape)
     print(k,round(H[i,jj]),'vertex',Q[i,jj].round(),'dy',round(dy[i]),'open',round(t[i,0],2),'gap',round(near[ft==k].max()))
if __name__=='__main__':
 for d in [1,-1]:
  test(d,dict(np.load(base/'qa'/('cloud%d.npz'%d))))
