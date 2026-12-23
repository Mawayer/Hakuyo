import sys; from lib import *
m=np.load('mesh.npz'); tex=np.load(sys.argv[3] if len(sys.argv)>3 else 'tex.npy').astype(float); p=dict(V=m['V'].astype(float),N=m['N'].astype(float),UV=m['UV'].astype(float),F=m['F'],tex=tex); f_=(0,.94,0)
R={'full':[(0,0,None,None),(35,12,None,None),(180,12,None,None),(35,35,None,None)],'face':[(0,0,f_,.52),(38,8,f_,.52),(-40,8,f_,.52),(15,28,f_,.56)],'back':[(180,12,f_,.56),(150,20,f_,.56),(210,20,f_,.56),(180,35,(0,.8,0),.9)],'side':[(-80,4,f_,.52),(-65,4,f_,.52),(80,4,f_,.52),(65,4,f_,.52)],'body':[(0,0,(0,.42,0),.6),(180,8,(0,.5,0),.6),(90,5,(0,.45,0),.6),(-60,10,(0,.45,0),.6)]}[sys.argv[1]]
sheet([[view([p],a,b,W=480,ss=2) if c is None else view([p],a,b,W=480,ss=2,center=c,size=z) for a,b,c,z in R]],sys.argv[2])
