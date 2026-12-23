from hero import *
def raster(xy,a,sh):
 out=np.zeros((*sh,a.shape[1]),'f')
 import math
 for ids in tri:
  b,c,d=xy[ids]
  u,v=c-b,d-b
  det=u[0]*v[1]-u[1]*v[0]
  if abs(det)<1e-6:continue
  x0=max(0,math.ceil(min(b[0],c[0],d[0])));x1=min(sh[1],int(max(b[0],c[0],d[0]))+1)
  y0=max(0,math.ceil(min(b[1],c[1],d[1])));y1=min(sh[0],int(max(b[1],c[1],d[1]))+1)
  if x0>=x1 or y0>=y1: continue
  x=np.arange(x0,x1)-b[0];y=np.arange(y0,y1)[:,None]-b[1]
  s=(x*v[1]-y*v[0])/det;t=(u[0]*y-u[1]*x)/det
  keep=(s>=0)&(t>=0)&(s+t<=1)
  q,r,h=a[ids]
  z=q+s[...,None]*(r-q)+t[...,None]*(h-q)
  o=out[y0:y1,x0:x1]
  keep &= z[:,:,0]>o[:,:,0]
  o[keep]=z[keep]
 return out
if __name__=='__main__':
 weights=(np.eye(24)[j]*w[...,None]).sum(1)
 m=raster(uv*1024-.5,np.c_[np.ones(len(pos)),pos,weights],(1024,1024))
 np.save(base/'qa/map.npy',m)
 proj=[]
 for d in [1,-1]:
  p=raster(pos[:,:2]*[900*d,-900]+[310,721],np.c_[1+d*pos[:,2],uv],(730,620))
  proj.append(p)
 p=np.hstack(proj)
 np.save(base/'qa/ortho.npy',p)
 o=img[tuple((p[:,:,[2,1]]*1024).astype(int).clip(0,1023).transpose(2,0,1))]
 o[p[:,:,0]==0]=[42,51,63]
 Image.fromarray(o).save(base/'qa/base.png')
