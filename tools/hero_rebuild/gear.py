"""The armor of packs 40a (tier 1) and 40b (tier 2, rare) painted again on the rebuilt body.
   The packs paint in body millimetres, so their own code runs here on the new texels; only the masks and a few
   heights (belt, hem, boot top) are mapped.   python gear.py <40a paint.py> <40b paint_40b.py> <assets/gear> <a|b>"""
import sys,re,pathlib,numpy as np; from PIL import Image,ImageColor; from scipy import ndimage as nd
A40,B40,OUT,WHICH=sys.argv[1:5]; S=2048; Q=np.load('m2.npz'); NM=list(Q['names']); full=Q['ok']; P=Q['part']; isp=lambda *a:np.isin(P,[NM.index(q) for q in a])
GR={'a':['hair'],'b':['face','skin','hand','thumb'],'c':['torso','lining','sleeve'],'d':['leg','boot','belt','buckle','strap','cowl','tail1','tail2']}; SH=np.ones((S,S))
for k in 'cd': SH[full&isp(*GR[k])]=np.load('s_%s.npy'%k)
WEAR=['torso','lining','belt','buckle','strap','sleeve','leg','boot']; OK=full&isp(*WEAR); pt=P[OK]; is_=lambda *a:np.isin(pt,[NM.index(q) for q in a]); X,Y0,Z=(Q['pos'][OK].astype(float)*1000).T; ok1=full.reshape(1024,2,1024,2).any((1,3)); own1=OK.reshape(1024,2,1024,2).any((1,3))
torso,sl,le,bo=is_('torso','lining','belt','buckle','strap'),is_('sleeve'),is_('leg'),is_('boot'); Y=Y0.copy()
Y[torso]=np.interp(Y0[torso],[285,419,480,700],[326,410,466,700]); Y[le]=np.interp(Y0[le],[143,220,288,430],[122,220,288,321]); Y[bo]=np.interp(Y0[bo],[0,85,111,152],[0,85,103,121])
if True:  # the wide sleeves: keep the packs' height along the arm
    pass
lum=SH[OK].clip(.62,1.12); AX=np.abs(X); neck=torso&(Y0>712); BOOTS=bo; ARMOR=(torso|sl|le)&~neck; BODY=torso&~neck; LEG=le; SLEEVE=sl; inner=is_('lining')
def write(rgb,mask,name):
    rgb=np.asarray(rgb,float).copy(); rgb[inner]*=.55; I=np.zeros((S,S,3)); M=np.zeros((S,S)); I[OK]=rgb*np.asarray(mask,float)[:,None]; M[OK]=mask; r=lambda a:a.reshape(1024,2,1024,2,*a.shape[2:]).mean((1,3)); w=r(M); c=r(I)/np.maximum(w,1e-9)[...,None]
    have=w>.0; d,j=nd.distance_transform_edt(~have,return_indices=True); grow=have|((d<=6)&~ok1); a=np.zeros((1024,1024,4),'u1'); a[...,:3]=(c[j[0],j[1]]+.5).clip(0,255); a[...,3]=255*grow; a[~grow]=0
    Image.fromarray(a).save(OUT+'/'+name+'.png',optimize=True); print(name,int(have.sum())); return a
T=lambda y,a:(685-y)*.88+(a-120)*.475
if WHICH=='a':
    s=open(A40,encoding='utf8').read(); i=s.index("rng=np.random.default_rng(411)"); s=s[i:]
    s=re.sub(r"shade=np\.where.*\n","",s); s=re.sub(r"def save\(mask,name\):\n(?: .*\n)+","",s); j=s.index(" layer=save("); s=s[:j]+" save(armor,'t1_'+name+'_armor'); save(boots,'t1_'+name+'_boots')\n"
    ns=dict(np=np,ImageColor=ImageColor,Image=Image,x=X,y=Y,z=Z,a=AX,front=Z>0,armor=ARMOR,boots=BOOTS,body=BODY,leg=LEG,sleeve=SLEEVE,shade=lum); ns['save']=lambda mask,name:write(ns['rgb'],mask,name); exec(compile(s,'40a','exec'),ns)
else:
    s=open(B40,encoding='utf8').read(); i=s.index("# Sleeve axis parameter t"); s=s[i:]; s=re.sub(r"\ndef save_layer\((?:.|\n)*?\n\n\ndef render_ortho\((?:.|\n)*?\n\n\n# ====","\n# ====",s); s=re.sub(r"    shoe\[layer.*\n    Image\.fromarray\(shoe\).*\n","",s); s=re.sub(r"    assert not .*\n","",s); s=re.sub(r"    render_ortho\(.*\n","",s)
    ns=dict(np=np,ImageColor=ImageColor,Image=Image,X=X,Y=Y,Z=Z,AX=AX,FRONT=Z>0,ARMOR=ARMOR,BOOTS=BOOTS,BODY=BODY,LEG=LEG,SLEEVE=SLEEVE,SHADE=lum,BASE=pathlib.Path('.'),save_layer=lambda rgb,mask,name,_:write(rgb,mask,name),__name__='__main__'); exec(compile("from __future__ import annotations\n"+s,'40b','exec'),ns)
