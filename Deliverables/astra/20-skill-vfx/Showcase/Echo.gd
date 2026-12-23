extends "res://Brush.gd"
# A faceted spectral armour bust drawn above a tapering mantle.
var origin
var fade
var sway
func pt(x,y):
 return origin+R*x+V*y
func panel(vertices,hex,a):
 var c=Color(hex,a*fade)
 var root=pt(vertices[0],vertices[1])
 for i in range(2,vertices.size()-2,2):
  tri(root,pt(vertices[i],vertices[i+1]),pt(vertices[i+2],vertices[i+3]),c)
func trace(vertices,hex,w=.014):
 for i in range(0,vertices.size()-2,2):
  streak(pt(vertices[i],vertices[i+1]),pt(vertices[i+2],vertices[i+3]),w,Color(hex,fade),w)
func knight(anchor,t):
 var up=smoothstep(7.,14.,t)
 fade=up*(1.-smoothstep(17.,28.,t))
 if fade<=0:return
 origin=anchor-R*.30+V*(.93+.44*up+.13*smoothstep(18.,28.,t))
 halo(origin,.99,1.22,Color("99d4f9",fade*.57))
 for i in 9:
  var x=(i-4)*.147
  var h=.59+.18*sin(i*5.5+t*.15)
  face(pt(x-.105,.04),pt(x+.105,.04),pt(x*1.26+.05,-h),pt(x*1.26-.02,-h-.14),Color("b6def2",fade*.68),Color("bddbf7",0))
 panel([-.62,.10,0,.27,.62,.1,.37,-.45,0,-.57,-.42,-.42],"5076a0",.8)
 for j in [-1,1]:
  var x=float(j)
  panel([x*.22,.13,x*.56,.11,x*.76,-.055,x*.68,-.24,x*.36,-.16],"d6e5ef",.92)
  for i in 3:
   var y=.08-.09*i
   trace([x*.35,y,x*.59,y-.03,x*.74,y-.14],"ffffff",.016)
  trace([x*.47,-.09,0,-.36,x*.41,-.23],"a4d0f6",.023)
  panel([0,.55,x*.19,.49,x*.30,.29,x*.25,.015,0,-.17],"90b0cf",.97)
  panel([x*.03,.32,x*.24,.36,x*.18,.13,x*.035,.04],"304863",.90)
  trace([x*.05,.225,x*.165,.271],"fff1bc",.034)
  panel([x*.026,.367,x*.24,.42,x*.49,.64,x*.32,.35,0,.286],"e3f4ff",.99)
  trace([0,.34,x*.24,.40,x*.49,.64],"ffe0a0",.023)
  trace([x*.024,.13,x*.166,.067,x*.265,.15],"f2faff",.015)
 panel([0,.628,.055,.405,0,.25,-.055,.405],"fff2c2",1.)
 trace([-.76,-.48,-.76,.62],"fff2be",.024)
 panel([-.76,.92,-.67,.59,-.76,.52,-.85,.59],"e5faff",.97)
 panel([.35,-.155,.632,-.025,.915,-.155,.88,-.44,.632,-.77,.39,-.44],"698bae",.9)
 trace([.35,-.155,.632,-.025,.915,-.155,.88,-.44,.632,-.77,.39,-.44,.35,-.155],"ffe7ae",.033)
 panel([.632,-.12,.70,-.29,.81,-.34,.632,-.585,.46,-.34,.56,-.29],"e2f4ff",1.)
 star(pt(.632,-.34),.175,Color("fff2c1"),fade)
