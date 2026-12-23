const fs=require("fs"), sh=require("sharp"), rows=require("./collection.json")
process.chdir(require("path").resolve(__dirname,".."))
const xml=s=>s.replaceAll("&","&amp;")
const shsvg=(w,h,body)=>Buffer.from('<svg width="'+w+'" height="'+h+'" xmlns="http://www.w3.org/2000/svg">'+body+'</svg>')
const label=(x,y,txt,sz=28,c="#ecd2ad",anchor="start",title=false)=>'<text x="'+x+'" y="'+y+'" font-size="'+sz+'" font-family="'+(title?'Georgia':'Segoe UI')+'" font-weight="'+(title?'normal':600)+'" fill="'+c+'" text-anchor="'+anchor+'">'+xml(txt)+'</text>'
const line=(x,y,x2,y2,c="#665343")=>'<path d="M'+x+' '+y+'L'+x2+' '+y2+'" stroke="'+c+'" stroke-width="2"/>'
const frame=(x,y,w,h,fill="#222834",stroke="#665343")=>'<rect x="'+x+'" y="'+y+'" width="'+w+'" height="'+h+'" fill="'+fill+'" stroke="'+stroke+'" stroke-width="2"/>'
let bg='<defs><radialGradient id="body"><stop stop-color="#303a49"/><stop offset="1" stop-color="#161923"/></radialGradient></defs>'
const dot=(x,y)=>'<path d="M'+x+' '+y+'l7 7 -7 7 -7 -7Z" fill="#b88c59"/>'
const type=i=>i<5?"GUARDIAN    /    PIKE":i<10?"DUELIST    /    TWIN BLADES":"GUARDIAN    /    KITE SHIELD"
const fmt=i=>String(i+1).padStart(2,"0")
;(async()=>{
for(let d of ["sheets","views"])fs.mkdirSync(d,{recursive:true})
let over=bg+frame(0,0,1800,1600,"#181a22")+label(56,64,"HAKUYŌ    /    DUSK COAST                                      ASTRA     39",22)+label(51,139,"Coastal armory",64,"#fff1d8","start",true)+label(1748,136,"5 PIKES      /      5 BLADE PAIRS      /      3 KITES",24,"#efc791","end")+line(51,168,1749,168)
let cells=[]
for(let [i,r] of rows.entries()){
 let title=type(i)
 let body=bg+frame(0,0,1800,1230,"url(#body)")+label(65,60,"HAKUYŌ     /     "+title+"     /     "+r.tier,24)+label(61,136,r.name,60,"#fff4de","start",true)+label(1731,64,"PACK 39     ·     "+fmt(i)+" / 13",24,"#c8bfaf","end")+label(1731,133,r.source,30,"#edc68f","end")+line(65,174,1735,174)+line(600,216,600,1020,"#454450")+line(1200,216,1200,1020,"#454450")
 for(let j=0;j<3;j++){
  let x=300+j*600
  body+=label(x,1090,["01    /    FRONT","02    /    PROFILE","03    /    REVERSE"][j],22,"#d3bd9e","middle")+dot(x,1116)
 }
 body+=line(65,1130,1735,1130)+label(900,1191,r.look,30,"#eee5d6","middle",true)
 let src="qa/"+r.id+".png"
 await sh(shsvg(1800,1230,body)).composite([{input:src,left:0,top:176}]).png().toFile("sheets/"+r.id+".png")
 let cut=await sh(src).extract({top:0,left:0,width:600,height:880}).resize(225,330).png().toBuffer()
 let x=54+i%5*341,y=194+Math.floor(i/5)*453
 over+=frame(x,y,326,435,"#202532","#393942")+label(x+18,y+36,r.tier,21,"#eabd80")+label(x+307,y+36,fmt(i),18,"#9ca6b0","end")+label(x+163,y+408,r.name,25,"#f5e5cc","middle",true)
 cells.push({input:cut,left:x+51,top:y+43})
 if(i<10)for(let v of ['iso','ots','turn',...(i>=5?['stow']:[])])fs.copyFileSync("qa/"+r.id+"_"+v+".png","views/"+r.id+"_"+v+".png")
 await sh(src).extract({left:0,top:0,width:600,height:880}).resize(360).png().toFile("views/"+r.id+".png")
}
over+=label(1116,1181,"THE FORGE PATH",22)+line(1118,1206,1730,1206)
for(let [i,txt] of ["Quest 2   /   Pine Shore Shrine","The Bell Warden   /   45% HP","Signature drop   /   8% Easy, 20% Hard","Old Haru   /   Shrine-Iron reforge","Chapter 2+   /   Elemental trials"].entries()){
 over+=label(1118,1268+i*54,["T1","T2","T2+","T3","T4"][i],25,"#e6aa67")+label(1218,1268+i*54,txt,24,"#e8e3d9")
}
await sh(shsvg(1800,1600,over)).composite(cells).png().toFile("armory.png")
let glbs={};for(let r of rows)glbs[r.id]=fs.readFileSync((r.id.startsWith("s")?"pairs/"+r.id+"_pair":"models/"+r.id)+".glb").toString("base64")
fs.writeFileSync("views/library.js","const rows="+JSON.stringify(rows)+", glbs="+JSON.stringify(glbs)+";")
console.log("13 sheets and overview rendered")
})()
