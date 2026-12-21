# Evaluate the original painted values in material-specific palettes.
a=np.asarray(im).astype('f')
r,g,b0=a.transpose(2,0,1)
y,x=np.indices(r.shape)
blade=(x<275)&(y>=114)&(g>66)
wrap=(r>1.68*g)&(r>56)
def ramp(t,keys):
 return np.stack([np.interp(t,[k[0] for k in keys],[k[1][i] for k in keys]) for i in range(3)],-1)
col=ramp(r,[(0,[0,0,0]),(39,[17,25,49]),(52,[47,40,61]),(61,[130,77,46]),(73,[232,157,75]),(98,[255,238,166])])
col[wrap]=ramp(r[wrap],[(50,[10,13,35]),(102,[22,26,55]),(124,[36,55,95]),(142,[65,119,143]),(160,[130,227,214])])
# guard
guard=(x<154)&(y>=87)&(y<114)&(r>20)
col[guard]=ramp(y[guard]+(r[guard]-58)*.28,[(82,[36,26,51]),(90,[129,69,42]),(93,[253,198,98]),(96,[255,239,177]),(99,[208,128,57]),(104,[119,62,43]),(108,[54,32,49]),(112,[255,205,112])])
u=np.where(x<137,x-69,x-205)
h=y-114
d=abs(u)
t=h/395
edge=d+np.maximum(h-275,0)**2*.0043
v=(g-114-42*t)*.76
core=ramp(t+v*.004,[(0,[19,27,66]),(.26,[22,65,116]),(.53,[20,146,169]),(.77,[85,219,216]),(1,[221,255,242])])
core+=np.where(u[...,None]<0,1,-1)*[10,19,20]+v[...,None]*.65
def ink(mask,c):core[mask]=c
ivory=ramp(v+np.where(u<0,13,-11)+t*19, [(-55,[84,114,163]),(-20,[152,187,205]),(4,[224,229,216]),(28,[255,249,222]),(55,[255,255,252])])
rim=39+6*np.sin(t*4)-np.maximum(0,42-h)*.36
ink(edge>rim-4,[19,54,89])
ink(edge>rim,ivory[edge>rim])
ink((edge>rim)&(edge<rim+3),[255,245,197])
ink(edge>64,[250,255,244])
ink(d<2.5,[189,255,241])
ink((h<106)&(d<(106-h)*.34),[231,164,77])
ink((h<97)&(d<(97-h)*.34),[25,33,71])
q=d/19+abs(h-60)/42
ink(q<1.05,[255,230,151])
ink(q<.86,[24,102,147])
ink((q<.75)&(u<0),[74,239,239])
ink((q<.75)&(u>=0),[40,181,208])
ink((q<.75)&(h<60-d),[217,255,246])
for start,size in [(105,1),(166,.70)]:
 s=(h-start)/(99*size)
 leaf=(s>0)&(s<1)&(abs(d-31*size*s)<9*size*np.sin(np.pi*s))
 ink(leaf,[245,255,230])
ink((d/7+abs(h-267)/25)<1,[248,255,227])
ink((h>289)&(d<(h-289)*.46),ivory[(h>289)&(d<(h-289)*.46)])
ink((h>290)&(d<2),[255,255,248])
col[blade]=core[blade]
Image.fromarray(np.clip(col,0,255).astype('uint8')).save('frostleaf.png')
