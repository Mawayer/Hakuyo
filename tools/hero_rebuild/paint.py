import warnings; warnings.filterwarnings('ignore')
from lib import *; from scipy import ndimage as nd; from ao import occ
S=2048; import sys; Q=np.load('m2.npz'); GR={'a':['hair'],'b':['face','skin','hand','thumb'],'c':['torso','lining','sleeve'],'d':['leg','boot','belt','buckle','strap','cowl','tail1','tail2']}; G=sys.argv[1]; NM=list(Q['names']); full=Q['ok']; ok=full&np.isin(Q['part'],[NM.index(q) for q in GR[G]]); m=np.load('mesh.npz'); V,NV,UV,F,P=m['V'].astype(float),m['N'].astype(float),m['UV'].astype(float),m['F'],m['part']
pos=Q['pos'][ok].astype(float)*1000; n=Q['nrm'][ok].astype(float); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9); part=Q['part'][ok]; TA=Q['ao'][ok].astype(float); src=Q['src'][ok].astype(float); x,y,z=pos.T
yy,xx=np.nonzero(ok); u=(xx+.5)/2; v=(yy+.5)/2  # in 1024 pixels
C=lambda h:np.array([int(h[i:i+2],16) for i in (0,2,4)])/255
ss=lambda a,b,t:(lambda q:q*q*(3-2*q))(np.clip((t-a)/(b-a),0,1))
lum=lambda c:c@[.3,.59,.11]
out=np.zeros((len(x),3))+.5
def ramp(t,stops):
    ks=[k for k,_ in stops]; cs=np.array([C(c) for _,c in stops]); return np.stack([np.interp(t,ks,cs[:,i]) for i in range(3)],1)
def put(sel,c,a=1.):
    a=np.broadcast_to(np.asarray(a,float),(len(x),))[sel][:,None] if np.ndim(a) else a; c=np.asarray(c); c=c[sel] if c.ndim==2 else c; out[sel]=out[sel]*(1-a)+c*a
def blur(val,sel,s):  # blur a per-texel value inside its own islands
    I=np.zeros((S,S));W=np.zeros((S,S)); I[yy[sel],xx[sel]]=val[sel]; W[yy[sel],xx[sel]]=1; r=nd.gaussian_filter(I,s)/np.maximum(nd.gaussian_filter(W,s),1e-4); o=val.copy(); o[sel]=r[yy[sel],xx[sel]]; return o
def seg(px,py,ax,ay,bx,by): t=np.clip(((px-ax)*(bx-ax)+(py-ay)*(by-ay))/((bx-ax)**2+(by-ay)**2),0,1); return np.hypot(px-ax-t*(bx-ax),py-ay-t*(by-ay)),t
is_=lambda *a:np.isin(part,[NM.index(q) for q in a])
rng=np.random.default_rng(45)
def noise(s,sel): 
    I=nd.gaussian_filter(rng.normal(size=(S//2,S//2)),s); I/=I.std(); return I[yy//2,xx//2]
L=lum(src); front=z>0
INK='2b1c29'
# ---------------------------------------------------------------- linen: haori and sleeves
torso,slv=is_('torso'),is_('sleeve'); lin=(src[:,0]>src[:,2]*1.08)&(L>.52)
d=np.where(lin,L,np.nan); 
for s in (torso,slv):
    med=np.nanmedian(d[s]); d[s]=np.where(np.isnan(d[s]),med,d[s])-med
d=blur(d,torso|slv,2.); 
fold=np.zeros(len(x)); th=np.degrees(np.arctan2(x,z))
def crease(sel,X_,Y_,ax,ay,bx,by,w,k):
    dd,t=seg(X_,Y_,ax,ay,bx,by); g=np.exp(-(dd/(w*(1.05-.75*t)))**2)*(1-t*.75); fold[sel]-=k*g[sel]; dd2,_=seg(X_,Y_+w*1.3,ax,ay,bx,by); fold[sel]+=.45*k*(np.exp(-(dd2/(w*1.1))**2)*(1-t))[sel]
arcx=th*2.3
for a,l,s_ in ((-150,46,14),(-118,34,-10),(-62,40,12),(-28,30,-14),(8,44,18),(30,30,-8),(62,42,-12),(112,36,10),(148,44,-14),(172,30,8)):
    crease(torso,arcx,y,a*2.3,478,a*2.3+s_,478+l,5.5,.10); crease(torso,arcx,y,a*2.3+6,420,a*2.3+6-s_*.8,420-l*1.15,6.5,.085)
armL=np.array([121.7,682.8,13.3]); hand_=np.array([240.8,452.4,4.4]); ax=(hand_-armL)/np.linalg.norm(hand_-armL); t_=(pos-armL)@ax; rad=pos-armL-t_[:,None]*ax; up=np.cross(ax,[0,0,1]); up*=np.sign(up[1]); up/=np.linalg.norm(up); w_=np.cross(up,ax); w_*=np.sign(w_[2]); phi=np.degrees(np.arctan2(rad@w_,rad@up)); ph2=phi*1.1
for a,t0,dl,da in ((60,128,52,20),(95,140,44,-16),(140,120,46,14),(-70,130,48,-16),(-120,138,40,14),(20,150,40,-10),(170,150,38,10)): crease(slv,ph2,t_,a*1.1,t0,a*1.1+da,t0+dl,6,.10)
tone=.62+d*1.5+fold
SH=np.ones(len(x)); SH[torso|slv]=(1+(tone-.62)*.95)[torso|slv]
put(torso|slv,ramp(tone,[(.18,'a8947f'),(.38,'c8b9a6'),(.62,'ece2cf'),(.85,'f8f0e0')]))
# the hem and the seams
band=lambda dist,w,soft=.8:1-ss(w-soft,w+soft,np.abs(dist))
hem=y-(291-6*np.cos(2*np.radians(th)))
put(torso,C('8f7660'),.85*band(hem,2.2)); put(torso,C('c8b9a6'),.55*(1-ss(3,16,hem)))
dash=lambda s,p,dty=.56:ss(-.12,.12,np.cos(s/p*2*np.pi)-np.cos(np.pi*dty))
put(torso,C('a08a70'),.75*band(hem-11,.95,.5)*dash(arcx,9))
cb=torso&~front; put(cb,C('8e7862'),.75*band(x-1,1.3)*(y>478)); put(cb,C('fbf4e6'),.35*band(x-4.5,1.6)*(y>478))
put(torso,C('ab957d'),.55*band(np.abs(th)-93,.55,.3)*(y<515))
seam=slv&(t_<22); put(slv,C('9c856d'),0)
# ---------------------------------------------------------------- the crossed collar (seen from the front)
def collar(ax_,ay,bx,by,w,sel,name=0):
    dd,t=seg(x,y,ax_,ay,bx,by); a=1-ss(w-.9,w+.9,dd); e=(1-ss(w+.8,w+3.4,dd)); put(sel,C('8f7a68'),.75*e)  # cloth shadow under the band
    L_=((x-ax_)*(by-ay)-(y-ay)*(bx-ax_))/np.hypot(bx-ax_,by-ay)
    col=ramp(.5-L_/w*.42+.05*np.sin(t*17),[(0,'1a2438'),(.45,'263750'),(.9,'3a5072')]); put(sel,col,a)
    put(sel,C('141c2e'),.9*a*band(dd-w+1.1,1.1,.6)); put(sel,C('8fa3c0'),.55*a*band(np.abs(L_)-w+5,.7,.4)*dash(t*np.hypot(bx-ax_,by-ay),8))
fr=torso&(n[:,2]>-.1)&front
v_in=fr&(y>560)&(y<704)&(np.abs(x+2)<(y-583)*.62); put(v_in,C('1f2b42'))
put(torso&(y>704),C('7a1826')); collar(-64,668,4,586,14.5,fr); collar(68,668,-66,478,15.5,fr)
lowb=fr&(y<424); w0=24; cx=-68-(424-y)*.03; dd=x-cx; a=(1-ss(w0-.8,w0+.8,np.abs(dd))); put(lowb,C('8f7a68'),.7*(1-ss(w0+1,w0+3.5,np.abs(dd)))); put(lowb,ramp(.5+dd/w0*-.35+.06*np.sin(y/11),[(0,'1a2438'),(.5,'263750'),(1,'3a5072')]),a); put(lowb,C('141c2e'),.9*a*band(np.abs(dd)-w0+1.2,1.2,.6)); put(lowb,C('8fa3c0'),.5*a*band(np.abs(dd)-w0+5,.7,.4)*dash(y,8)); put(lowb,C('141c2e'),.8*a*band(hem,2.2))
# lining
li=is_('lining'); put(li,ramp(ss(414,398,v),[(0,'6d5c56'),(1,'8d7a6c')]))
# ---------------------------------------------------------------- cuffs
inner=slv&((n*rad).sum(1)<-0)&(t_>205); cuff=slv&(t_>240)&~inner; ct=(t_-240)/28
put(slv&~cuff,C('927c68'),.8*np.where(t_<240,1-ss(1.,5.5,240-t_),0)); put(cuff,ramp(.55-.35*ct+.12*np.cos(np.radians(phi-40)),[(0,'1a2438'),(.5,'263750'),(1,'40587c')])); put(cuff,C('131b2c'),.9*band(t_-240.6,1.4)); put(cuff,C('131b2c'),.8*band(t_-267.5,1.5)); put(cuff,C('93a6c2'),.6*band(t_-261,.8,.4)*dash(ph2,8)); put(inner,ramp((268-t_)/50,[(0,'25314a'),(1,'10151f')]))
# ---------------------------------------------------------------- rope belt
be=is_('belt'); s=(u-6)/620*2*np.pi*134; put(be,C('6f452c')); yb=y-449
for k in (1,-1):
    e=yb*k-21.5; b=be&(np.abs(e)<9); put(b,ramp((e+9)/18,[(0,'4a2a1b'),(.25,'70452c'),(.6,'94623e'),(1,'5a3522')])); put(b,C('3a2017'),.95*band(e+7.8,1.5)); put(b,C('d2a874'),.45*band(e-1.2,.7,.4)*dash(s,9))
c_=be&(np.abs(yb)<13.2); p_=(s*.55+yb*.62)/8.4; q=p_-np.floor(p_); put(c_,ramp(q,[(0,'4a2c1c'),(.12,'6d4429'),(.5,'c08a55'),(.72,'a87245'),(1,'4a2c1c')])); put(c_,C('3a2017'),.55*ss(8,13.5,np.abs(yb)))
bk=is_('buckle'); U_,W_=(u-184)/18,(v-721)/21; r_=np.maximum(np.abs(U_),np.abs(W_)); put(bk,ramp(.6-W_*.35-U_*.12,[(0,'7e5a26'),(.5,'c99848'),(1,'f4d68c')])); put(bk,C('5a3a1a'),band(r_-.80,.05,.03)); put(bk,C('4a2c1c'),(1-ss(.50,.54,r_))*1.); put(bk,C('8a5a38'),(1-ss(.42,.46,r_))*1.); put(bk,C('f6dfa0'),(np.abs(W_)<.09)*(U_>-.55)*(U_<.35)*1.); put(bk,C('5a3a1a'),band(np.abs(W_)-.13,.035,.02)*(U_>-.5)*(U_<.35))
st=is_('strap'); U_,W_=(u-216)/10,(v-732)/32; q=(W_*4.2+np.abs(U_)*.5)%1; put(st,ramp(q,[(0,'4a2c1c'),(.2,'8a5a38'),(.6,'c79560'),(1,'4a2c1c')])); put(st,C('3f2618'),ss(.62,.8,np.abs(U_))); put(st,C('c99848'),(W_>.55)*(W_<.72)*1.); put(st,C('8a5a38'),(W_>.72)*1.)
# ---------------------------------------------------------------- trousers
le=is_('leg'); d=np.where((src[:,2]>src[:,0])&(L>.08),L,np.nan); med=np.nanmedian(d[le]); d=blur(np.where(np.isnan(d),med,d)-med,le,3.); lx=np.degrees(np.arctan2(x-105,z-15))
fold[:]=0
for a,y0,dx,dl in ((-20,166,26,30),(30,170,-22,26),(75,164,-18,34),(140,168,20,26),(-90,166,20,30),(-140,170,-18,28),(0,232,40,8),(-40,205,30,12),(170,225,-40,8)): crease(le,lx*1.0,y,a,y0,a+dx,y0+dl,6,.16)
SH[le]=(1+(d*3.2+fold)*.7)[le]; put(le,ramp(.5+d*3.2+fold+.05*(y-220)/60,[(.05,'141c2e'),(.3,'1d2a42'),(.52,'2a3c59'),(.85,'41597f')])); put(le,C('141c2e'),.8*band(lx-84,1.6,.8)); put(le,C('4d678e'),.35*band(lx-79,1.3,.8)); put(le,C('10172a'),.75*(1-ss(143,153,y)))
# ---------------------------------------------------------------- boots
bo=is_('boot'); d=np.where(src[:,0]>src[:,2],L,np.nan); med=np.nanmedian(d[bo]); d=blur(np.where(np.isnan(d),med,d)-med,bo,2.5); bx=np.degrees(np.arctan2(x-113,z-12)); foot_=bo&(v>646)
put(bo,ramp(.48+d*2.2+.12*(n[:,1])+.05*np.cos(np.radians(bx)),[(.1,'40251a'),(.35,'5c3823'),(.55,'7b4e32'),(.85,'a8744a')]))
SH[bo]=(1+d*1.6)[bo]; notch=np.exp(-(np.radians(bx)/.30)**2); edge=101+20*notch; cf=bo&(y>edge-3)&(v<648); put(cf,ramp(.45+.4*(y-100)/50+.08*np.sin(np.radians(bx*3)),[(0,'6b4229'),(.5,'8f6040'),(1,'b27f55')])); put(cf,C('3a2117'),.9*band(y-edge-1,2.0)); put(cf,C('dcb27e'),.6*band(y-edge-8,.8,.4)*dash(bx*1.2,8)); put(cf,C('4a2c1c'),.5*ss(146,153,y))
sh=bo&~cf; put(sh,C('3a2117'),.75*(1-ss(0,12,edge-y))*(y>78)); 
toe=np.hypot((x-124)*.95,(z-92)*1.0+(y-50)*.35); put(sh&(z>45)&(y>20),C('452819'),.8*band(toe-46,1.4)); put(sh&(z>45)&(y>20),C('c08a5a'),.4*band(toe-43,1.4))
put(sh&(z>18)&(y>52)&(y<96),C('452819'),.55*np.maximum(band((y-80)+.012*(x-113)**2,1.3),band((y-70)+.010*(x-113)**2-2,1.2))); hl=np.hypot(z+62,(y-18)*1.); put(sh&(z<0)&(y>20),C('452819'),.7*band(hl-42,1.4))
so=bo&(y<20.5); put(so,C('35211a')); put(so,C('5a3b2b'),.7*band(y-16.5,1.3)); put(bo,C('20140f'),band(y-20.6,1.4)*(y<24)); put(so&(y<2),C('241712'))
# ---------------------------------------------------------------- scarf
cw=is_('cowl'); red=(src[:,0]>src[:,1]*2)&(L>.12); d=np.where(red,L,np.nan); med=np.nanmedian(d[cw]); d=blur(np.where(np.isnan(d),med,d)-med,cw,1.6); vv=(v-344)/126; al=np.radians((u-642)/376*360-180)
wr=np.sin((vv*2.15+.10*np.cos(al*1)+.05*np.sin(al*2+1))*2*np.pi); fine=np.sin((vv*6.0+.35*np.sin(al*1.5)+.2*np.cos(al*3))*2*np.pi)
put(cw,ramp(.52+d*2.6+.15*wr+.05*fine,[(.05,'5e1220'),(.25,'7a1826'),(.5,'c12b2b'),(.75,'d63a32'),(1.,'ea5a43')])); put(cw,C('5e1220'),.8*(1-ss(.10,.22,vv))+0); put(cw,C('5e1220'),.8*ss(.86,.95,vv)); 
for nm,y0,h,ln in (('tail1',502,61,305),('tail2',594,55,238)):
    ta=is_(nm); a=(u-642)/376; mid=(v-y0)/h*2-1; mm=a*ln; outer=ta&(v>y0-1.5)&(v<y0+h+1)
    st_=.5+.16*np.sin(mid*4.2+a*2.2+.6)+.07*np.sin(mid*9+a*5)-.10*(a>0)*(1-ss(.0,.22,a))*1.2; put(ta,ramp(st_,[(.1,'7a1826'),(.35,'a32228'),(.55,'c82e2c'),(.85,'df4a3a')])); put(ta&~outer,C('7a1826'),.75)
    put(outer,C('6a1522'),.8*band(np.abs(mid)-.93,.05,.03)); put(outer,C('f4ebdc'),.80*band(np.abs(mid)-.76,.026,.014)*dash(mm,10)*(a>.45)); put(outer,C('f4ebdc'),.85*band(mm-(ln-24),1.0,.6)*dash(mid*32,9)*(np.abs(mid)<.76))
    if nm=='tail1':  # the stitched Hakuyo sprig: a stem and three leaves
        X_=mid*31; Y_=mm-(ln-62)
        dd,_=seg(X_,Y_,-2,30,3,-26); put(outer,C('f4ebdc'),band(dd,1.7,.6))
        for lx_,ly,an,sz in ((3,-26,-88,32),(3,-2,-36,28),(-1,10,-144,28)):
            q=np.radians(an); e=(X_-lx_)*np.cos(q)+(Y_-ly)*np.sin(q); f_=-(X_-lx_)*np.sin(q)+(Y_-ly)*np.cos(q); tt=np.clip(e/sz,0,1); wd=.33*sz*np.sin(np.pi*tt**.8); di=np.abs(f_)-wd; in_=(e>0)&(e<sz); put(outer&in_,C('f4ebdc'),band(di,1.75,.6)); put(outer&in_,C('f4ebdc'),.85*band(f_,.8,.5)*(tt<.8))
# ---------------------------------------------------------------- skin
SK=[(.0,'b9706a'),(.3,'e0a287'),(.55,'f3c7a6'),(.8,'fbdcc2'),(1.,'ffe8d4')]
ha=is_('hand','thumb'); sk=is_('skin'); fa=is_('face'); hb=np.load('skel.npz'); i_=list(hb['names']).index('LeftHand'); hp=(pos*.1@hb['ib'][i_][:3,:3].T)*1.+hb['ib'][i_][:3,3]*1.
hp=(np.c_[pos/1000,np.ones(len(x))]@hb['ib'][i_].T)[:,:3]*10  # mm
put(ha,ramp(.62-.10*ss(20,-30,hp[:,1])+.0*x,SK)); hd=is_('hand')
for zz in (-17.5,-1.5,14.5): 
    c1=hd&(hp[:,1]>52); put(c1,C('b9725f'),.85*band(hp[:,2]-zz-(hp[:,1]-60)*.02*np.sign(zz),1.15,.7)*ss(52,64,hp[:,1])); put(c1,C('ffe3cf'),.35*band(hp[:,2]-zz-3.4,1.5)*ss(55,68,hp[:,1]))
put(hd,C('e8a58e'),.45*np.exp(-((hp[:,1]-57)/7)**2)*(hp[:,0]<0)); put(is_('thumb'),C('e8a58e'),.35*ss(20,0,hp[:,1]))
sl=L-np.median(L[sk]); put(sk,ramp(.54+sl*1.1-.18*ss(790,740,y),SK))
# under the jaw it is dark, so the chin reads against the scarf; skin behind the ears is hidden under hair colour
put(sk,C('a8625c'),.8*ss(-.25,-.75,n[:,1])*(y<800)*(np.abs(x)<150)); put(sk,C('99a3bf'),1.*(z<-42))
# the face
put(fa,ramp(.66-.16*ss(800,752,y)-.12*ss(105,150,np.abs(x))+.03*n[:,1],SK)); put(fa,C('a8625c'),.75*ss(-.72,-.93,n[:,1])*(y<800))
hsel=np.isin(P[F[:,0]],['hair']); A=V[F[hsel][:,0]];E1=V[F[hsel][:,1]]-A;E2=V[F[hsel][:,2]]-A; idx=np.flatnonzero(fa&(xx%2==0)&(yy%2==0)); sd=np.array([-.28,.80,.53]); sd/=np.linalg.norm(sd)
import os; t=np.load('hs.npy') if os.path.exists('hs.npy') and len(np.load('hs.npy'))==len(idx) else occ(pos[idx]/1000+n[idx]*.001,np.tile(sd,(len(idx),1)),A,E1,E2,.0005,.045); np.save('hs.npy',t); SI=np.zeros((S,S)); SI[yy[idx],xx[idx]]=t<9; SI=np.kron(SI[::2,::2],np.ones((2,2))); sh_=SI[yy,xx]; sh_=blur(sh_,fa,2.2); sh_=ss(.35,.65,sh_)*ss(838,892,y)
put(fa,C('dc9d8c'),.62*sh_)
bl=lambda cx_,cy,rx,ry:np.exp(-(((np.abs(x)-cx_)/rx)**2+((y-cy)/ry)**2)); put(fa,C('ee9080'),.55*bl(104,836,26,14))
put(fa,C('d98b74'),.8*band(np.hypot((x-1.5)/1.5,(y-829)/1.)-0,2.4,1.4)); put(fa,C('fff0e2'),.75*np.exp(-((x+2)**2+(y-838)**2)/9.))
def eye(sgn):
    X=x*sgn-79; Y=y-879; f=fa&(np.abs(X)<64)&(Y>-52)&(Y<80)
    wd_=lambda X:np.where(X<0,37.5,43.); top=lambda X:34*np.maximum(1-np.abs(X/wd_(X))**2.3,0)**.62; bot=lambda X:-34*np.maximum(1-np.abs(X/wd_(X))**2.5,0)**.60
    tp,bt=top(X),bot(X); ins=ss(-1,1,tp-Y)*ss(-1,1,Y-bt)*(X>-37.5)*(X<43)
    put(f,C('fbf6f2'),ins); put(f,C('b9aecb'),.75*ins*(1-ss(6,19,tp-Y)))
    ir=np.hypot((X+0)/28.5,(Y+1)/35.5); io=(1-ss(.965,1.035,ir))*ins; ty=(Y+34)/66
    put(f,ramp(ty,[(0,'ffdc86'),(.22,'ffc858'),(.45,'eda02c'),(.68,'b8651a'),(.95,'5b2a14')]),io); put(f,C('4a2214'),io*ss(.84,.95,ir)); 
    put(f,C('ffe6a0'),.75*io*np.exp(-((X/15)**2+((Y+21)/6.5)**2))); pu=np.hypot(X/11.6,(Y-1)/16); put(f,C('2e1319'),(1-ss(.93,1.07,pu))*ins); put(f,C('8a4316'),.5*io*band(pu-1.35,.16,.12)*(Y<8))
    put(f,C('2e1319'),.45*io*(1-ss(5,15,tp-Y)))
    hx=X*sgn; h1=np.hypot((hx+11)/8.2,(Y-14)/8.6); put(f,C('ffffff'),(1-ss(.9,1.1,h1))*ins); h2=np.hypot((hx-11)/4.2,(Y+15)/4.4); put(f,C('fff4d6'),.92*(1-ss(.85,1.15,h2))*ins)
    # lashes: a heavy arch with a wing, a light lower line, a crease above
    th_=5.4+4.2*ss(-30,28,X)-2.2*ss(-22,-37,X); dl=Y-tp; wing=(X>34)&(X<56); body=(1-ss(th_-.8,th_+.8,dl))*ss(-2.6,-1.,dl)*(X>-39.5)*(X<45); put(f,C('2e1e24'),body)
    dd,tw=seg(X,Y,35,top(np.array(35.))+4,51,11); put(f,C('2e1e24'),1-ss(6.2-4.9*tw-.7,6.2-4.9*tw+.7,dd)); dd,tw=seg(X,Y,42,3,40,-11); put(f,C('2e1e24'),.9*(1-ss(2.3-1.5*tw-.6,2.3-1.5*tw+.6,dd)))
    put(f,C('6e4038'),.85*band(Y-bt+1.2,1.35,.7)*ss(-37,-30,X)*(1-ss(32,41,X))); cr=Y-tp-17-.05*X; put(f,C('b9725f'),.75*band(cr,1.2,.8)*ss(-30,-14,X)*(1-ss(28,42,X)))
    # brow: calm, set a little inward
    by=65.5+.03*(X+20)-.0062*(X+1)**2; wd=4.3-2.2*ss(6,38,X)-1.2*ss(-22,-34,X); a_=(1-ss(wd-.8,wd+.8,np.abs(Y-by)))*(X>-35)*(X<40); put(f,C('5a5370'),.95*a_); put(f,C('9aa3c2'),.55*a_*band(Y-by-.8,1.2,.8))
for q in (1,-1): eye(q)
my=803+.0105*x**2; w=2.1-1.1*ss(8,24,np.abs(x)); put(fa,C('87403c'),(1-ss(w-.6,w+.6,np.abs(y-my)))*(np.abs(x)<25)); put(fa,C('d98b74'),.6*np.exp(-((y-792)/2.6)**2-(x/9)**2))
# ---------------------------------------------------------------- hair
hr=is_('hair'); q=np.percentile(L[hr],[4,20,50,80,95]) if hr.any() else [0,.2,.5,.8,1]; t=np.interp(L,q,[.12,.34,.52,.72,.95]); t=blur(t,hr,.7); wide=blur(t,hr,14); t=np.clip(.48+(t-.5)*1.05+.85*(t-wide),0,1); rv=pos/1000-[0,.95,-.01]; rd=np.linalg.norm(rv,axis=1); inw=ss(.15,-.25,(n*rv).sum(1)/rd)
t=t+.07*ss(860,1080,y)-.03*ss(900,790,y)-.15*inw
# the back: uneven, overlapping, pointed clumps in two tiers instead of even ribs
dn=rv/np.maximum(rd,1e-6)[:,None]; ph_=np.degrees(np.arctan2(dn[:,0],-dn[:,2])); po=np.degrees(np.arccos(np.clip(dn[:,1],-1,1))); arc=np.sin(np.radians(np.clip(po,8,172)))*rd*1000*np.pi/180
bt_=.47+.05*np.sin(np.radians(ph_*5+20)); nz=noise(7,None)
def tier(cs,ws,ts,base,seed):
    global bt_
    for i,(c0,w0,tp0) in enumerate(zip(cs,ws,ts)):
        lean=(po-60)*.10*(1 if i%2 else -1); g=lambda p:w0*(1-np.clip((p-(tp0-44))/44,0,1)**1.7)*(p<tp0); hw=g(po); s_=(ph_-c0-lean); d_=(hw-np.abs(s_))*arc; sh=((g(po-5)-np.abs(s_+3))*arc>0)&(d_<0); bt_=np.where(sh&(po>45),bt_-.17,bt_)
        u_=s_/np.maximum(hw,1e-3); v_=base+.11*np.cos(u_*1.5)-.10*ss(.1,1,u_)-.20*ss(34,12,po)-.10*ss(tp0-30,tp0,po); hi=np.exp(-((po-(50+5*np.sin(c0)+7*u_**2))/(6.5+2*np.sin(c0*3)))**2)*ss(.95,.45,np.abs(u_))*ss(-.9,.1,nz); v_=v_+.30*hi+.07*np.exp(-((u_+.35)/.12)**2)*ss(60,75,po); v_=np.where(d_<2.6,v_-.34*(1-ss(.8,2.6,d_)),v_); bt_=np.where(d_>0,v_,bt_)
tier([-88,-55,-19,21,50,84],[21,19,22,24,17,22],[112,124,133,121,130,113],.50,1); tier([-72,-34,3,41,71],[20,25,18,26,17],[86,103,93,106,88],.57,2)
bw=ss(104,84,np.abs(ph_))*ss(6,16,po)*ss(.0,.3,(n*dn).sum(1)); t=t*(1-bw)+bt_*bw
put(hr,ramp(t,[(0,'707a9c'),(.2,'8b96b6'),(.42,'aab6d3'),(.6,'bfcbe6'),(.8,'d9e2f4'),(1.,'f1f5ff')]))
# ---------------------------------------------------------------- soft occlusion, then a whisper of brush
a=TA; k=np.where(is_('torso')&(y>704),.1,1)*np.where(fa,.25,np.where(hr,.32,.75)); a=ss(.12,.75,a)*k
tint=np.where(sk[:,None]|fa[:,None]|ha[:,None],C('c07a72'),np.where(hr[:,None],C('8a92ac'),C('4c3a50'))); out=out*(1-a[:,None])+out*tint*a[:,None]*1.05
br=noise(1.6,None)*.007+noise(9,None)*.010; out=np.clip(out*(1+np.where(fa,.25,1)*br)[:,None],0,1)
np.save('s_%s.npy'%G,(SH*(1-.42*ss(.12,.75,TA))).astype('f4')); np.save('o_%s.npy'%G,out.astype('f4'))
