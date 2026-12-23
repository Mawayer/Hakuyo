// Hakuyō • ink drawings on a 128-unit grid. Run from the pack with Node + sharp.
const fs=require('fs'),sharp=require('sharp')
const ink='#1b1722',iv='#fff3d7',gold='#ffd073',rust='#7d3d28',red='#c94638',steel='#94b0c6',slate='#465572',teal='#53c8bf',navy='#263044'
const palettes={iron:['f7f2de','91acc3','3c4c66'],copper:['fff2ae','d2924e','753923'],hide:['f3ad67','a45430','542635'],paper:['fff9db','efd39d','af724a'],deep:['718399','374764','191727'],red:['ff8065','c9353a','631c36'],ruby:['ff8264','e72b47','760e39'],sea:['a5f6dc','28abae','145572'],indigo:['729fd1','3959a2','242049'],blue:['72cfec','26729e','1a3152'],pine:['a4cd87','438271','164550'],moss:['e3ee97','96b95a','31634d'],sun:['fff3ad','ffc049','ab4d25'],snow:['edfff3','87e8fc','3e87c4'],plum:['df9cb0','90456f','3d2748'],coal:['71717f','373441','251d2f'],linen:['fff8e4','d2c9bc','918596']}
const defs='<defs>'+Object.entries(palettes).map(([k,a])=>'<linearGradient id="'+k+'" x1=".2" y1="0" x2=".65" y2="1"><stop stop-color="#'+a[0]+'"/><stop offset=".48" stop-color="#'+a[1]+'"/><stop offset="1" stop-color="#'+a[2]+'"/></linearGradient>').join('')+'</defs>'
const c=x=>palettes[x]?'url(#'+x+')':x
const style=(f,w=0,s=ink)=>' fill="'+c(f)+'" stroke="'+(w?c(s):'none')+'" stroke-width="'+w+'"'
const P=(d,f,w,s)=>'<path d="'+d+'"'+style(f,w,s)+'/>',A=(d,f,w=4,s)=>P(d,f,w,s),L=(d,s=ink,w=3)=>P(d,'none',w,s)
const E=(x,y,a,b,f,w,s)=>'<ellipse cx="'+x+'" cy="'+y+'" rx="'+a+'" ry="'+b+'"'+style(f,w,s)+'/>',C=(x,y,r,f,w,s)=>E(x,y,r,r,f,w,s)
const B=(x,y,w,h,r,f,t,s)=>'<rect x="'+x+'" y="'+y+'" width="'+w+'" height="'+h+'" rx="'+r+'"'+style(f,t,s)+'/>'
const G=(tr,body)=>'<g transform="'+tr+'">'+body+'</g>',at=(x,y,body,sc=1,r=0)=>G('translate('+x+' '+y+') rotate('+r+') scale('+sc+')',body),rot=(r,b,x=64,y=64)=>G('rotate('+[r,x,y].join(' ')+')',b),mirror=b=>G('translate(128 0) scale(-1 1)',b),sym=b=>b+mirror(b)
const times=(n,fn)=>Array.from({length:n},(_,i)=>fn(i)).join('')
const riv=(x,y,r=4,f='copper')=>C(x,y,r,f,2.2)+C(x-1,y-1,r*.36,iv)
const gem=(x,y,r=10,f='copper')=>at(x,y,A('M0 -14 10 0 0 14 -10 0Z',f,2.8)+P('M0 -11 0 1 -7 0Z',iv)+P('M7 0 0 11 0 1Z','#291c37'),r/10)
const leaf=(x,y,sc=1,angle=0,f='moss',edge=4)=>at(x,y,A('M0 0 Q-31 -22 -2 -66 Q23 -32 10 -11Z',f,edge)+P('M0 -3 -2 -55 Q-16 -20 0 -3','#fff6c1')+P('M0 -5 1 -33 9 -43 1 -27Z',ink),sc,angle)
const cord=(path,f='red',w=8)=>L(path,ink,w+5)+L(path,f,w)+L(path,'#ffd697',1.3)
const seal=(x,y,s=1)=>at(x,y,A('M-11 -7 -3 -13 8 -11 13 -2 10 10 0 13 -12 7Z','red',2.7)+L('M-6 0 0 -6 6 0 0 6Z',gold,2.5),s)
const rows=[]
let group='Supplies'
const ids=('qitem_ferry_tag item_leaf_01 qitem_cargo_crate qitem_indigo_cloth qitem_offering_bell qitem_torn_page qitem_censer_shard qitem_warden_cord pot_hp_small pot_hp_large mat_dusk_sage mat_pine_wood mat_basalt_ore wpn_t1_pike sec_t1_kite cos_pine_cape arm_t1_guardian_gloves item_checkpoint_scroll').split(' ')
function item(id,name,body,where,kind='item'){rows.push({id,name,group,kind,body,where,source:ids.includes(id)?'plan':kind==='item'?'proposed':'overlay'})}
function flask(i){
 const sea=i===3,y=[36,30,23,31][i],wid=[13,16,20,13][i]
 let shape=['M48 46 48 58 Q30 68 35 100 Q38 112 64 112 Q90 112 93 100 Q98 68 80 58 L80 46Z','M46 40V51 C0 71 25 114 64 114 C103 114 128 71 82 51 V40Z','M43 36V44L17 59 14 93 29 111 99 111 114 93 111 59 85 44V36Z','M49 45V52L22 87Q12 110 41 112H87Q116 110 106 87L79 52V45Z'][i]
 let liquid=['M41 78Q50 72 64 78T87 78L86 98Q83 106 64 106T42 98Z','M34 72 Q48 64 64 70 T96 70 C106 95 82 108 64 108 C45 108 24 95 34 72Z','M24 68 Q41 59 64 66T104 66L107 91 96 104H32L21 91Z','M43 72 Q54 67 65 73T88 72L101 94Q104 106 88 106H39Q22 105 28 94Z'][i]
 let glass=A(shape,'iron',5)+P(liquid,sea?'sea':'ruby',2.3,sea?'#185565':'#86223a')
 glass+=P(['M43 69 53 62 46 82 43 95Z','M35 69Q38 62 54 56Q41 69 39 84Q33 86 35 69','M25 63 45 51 34 65 29 92 23 88Z','M52 60 57 64 33 94 34 84Z'][i],iv)
 glass+=P(['M81 82 86 80 83 99 73 102Z','M95 76Q98 96 73 102L87 91Z','M94 69 104 68 106 90 95 103 84 103 95 91Z','M86 80 99 98 94 103 83 103 90 96Z'][i],sea?'#136486':'#921433')
 let neck=at(64,y,B(-wid,-15,wid*2,20,3,'hide',4)+B(-wid-1,-16,wid*2+2,6,2,'copper',2.4)+B(-wid-6,-2,wid*2+12,14,4,i===2?'copper':'iron',4)+L('M-12 2H-5',iv,3))
 let bars=sea?leaf(64,100,.47,25,'paper',4)+C(78,85,4,iv)+C(53,94,3,iv):times(i+1,k=>at(64+(k-i/2)*13,[91,87,85][i],B(-4,-10,8,20,2,iv,2.2)))
 return glass+neck+(i===2?sym(A('M44 43 19 57 18 70 29 67 48 48Z','copper',3)+riv(28,60,3)):i===3?cord('M50 48 Q40 53 31 42L20 48M45 47 32 62','pine',6):'')+bars
}
;['Small HP Potion','Medium HP Potion','Large HP Potion','Seafoam Draught'].forEach((n,i)=>item(['pot_hp_small','pot_hp_medium','pot_hp_large','pot_seafoam_draught'][i],n,flask(i),'§3'))
const cube=A('M-23 -12 -10 -19 16 -17 23 -9 21 10 8 16 -15 14 -24 6Z','hide')+P('M-21 -10 -8 -16 15 -14 20 -9 10 -4 -13 -4Z','#ffb755')+L('M-10 -13 -13 -4M2 -14 -1 -5M13 -13 10 -6','#653031',3)+P('M-16 1 10 -1 8 6 -10 10Z','#df6740')+C(2,3,2,iv)+C(-8,6,1.7,iv)
item('food_salted_pine_skewer','Salted Pine Skewer',rot(37,A('M64 -1 69 15 68 123 60 123 60 16Z','copper')+leaf(65,94,.63,-70,'pine')+leaf(61,93,.72,65)+at(64,84,cube,1,4)+at(64,56,cube,.96,-6)+at(64,29,cube,.86,3)+L('M53 41H74M49 70H80','#b2cf66',5)),'§3')
item('item_checkpoint_scroll','Checkpoint Scroll',rot(31,A('M37 21H93V106H37Z','paper',5)+P('M42 30 80 32 46 87Z',iv)+L('M46 39H79M46 45H68M55 87H80','#a36a44',3)+times(2,k=>at(64,24+k*80,B(-38,-4,76,9,3,'hide',4)+B(-30,-10,60,19,5,'paper',4)+L('M-24 -5H19',iv,3)+L('M-18 -8V8M19 -8V8',rust,2)))+cord('M36 68 92 55M37 57 91 70','red',6)+seal(65,63,1.32)),'§3')
group='Gathering & crafting'
item('mat_dusk_sage','Dusk Sage',L('M37 112 84 30M35 87 76 84M47 91 31 46','#1d322f',8)+leaf(43,92,1,-16,'pine')+leaf(52,85,1.18,28)+leaf(54,88,.99,76,'pine')+leaf(45,93,.66,-56)+leaf(50,92,.68,105)+times(5,i=>at(78+i*6,41-i*6,E(0,0,8-i*.5,10-i*.5,'plum',3)+C(-2,-3,2,iv)))+cord('M31 88 52 102','copper',6),'§4')
function log(x,y,a,s){return at(x,y,A('M-42 -15H34Q56 -8 41 13L-38 18Z','hide')+L('M-26 -10 8 -8M-15 7 32 4M4 10 13 9',rust,3)+P('M-30 -11 27 -12 12 -6 -15 -5Z','#e89956')+E(-36,1,14,17,'paper',3.8)+E(-36,2,7,10,'copper',2,rust)+C(-37,2,3,rust),s,a)}
item('mat_pine_wood','Pine Wood',log(56,48,-32,.96)+log(75,73,-32,1)+log(60,69,-32,.99)+cord('M43 42 55 43 81 83 81 90','paper',8)+L('M43 39 39 25M41 37 22 30M43 34 51 19','#3b7560',5),'§4')
item('mat_basalt_ore','Basalt Ore',A('M12 87 26 51 43 47 54 24 80 15 102 38 103 63 115 80 101 103 59 111 24 102Z','deep',5)+P('M15 87 29 54 56 62 38 89Z M54 28 80 19 96 36 64 49Z M66 67 99 42 95 68 79 79Z','iron')+P('M41 90 56 62 63 52 74 79 58 103Z M81 83 97 70 112 80 96 94Z','#718199')+L('M25 87 39 82 52 56 67 52 79 26M70 102 82 82 100 79','#d18651',5)+L('M41 80 53 56 65 53M82 82 98 79',iv,2.6),'§4')
item('mat_sea_salt_resin','Sea-Salt Resin',A('M61 13C70 36 104 55 97 85Q91 114 57 112C26 111 14 81 36 52Z','sun',5)+P('M31 78 48 48 66 32 45 78 50 97Z','#fff2a8')+P('M51 95 68 77 86 50 94 78 82 99Z','#df6526')+C(61,62,5,iv)+C(66,90,7,'#ffdb65')+times(3,i=>at([78,96,99][i],[96,79,101][i],A('M-12 -4 1 -14 12 -5 8 11 -7 12Z','linen',3)+P('M-10 -3 1 -12 10 -5 0 0Z',iv),[1,.83,.67][i],i*26)),'§2, §4–5')
item('mat_pale_ash_pinch','Pale Ash Pinch',A('M12 83 45 51 111 61 116 89 73 112 30 101Z','paper',4)+P('M17 83 66 92 110 65 97 95 73 108 31 98Z','#b17553')+A('M21 80 40 63 47 53 60 46 65 37 80 49 85 61 105 75 74 93 41 90Z','linen')+P('M24 79 53 56 65 41 61 63 45 69 40 83Z',iv)+P('M53 83 70 61 65 76 81 69 75 86Z','#787181')+L('M24 84 73 97 110 78',iv,4)+times(5,i=>gem([47,74,38,90,59][i],[30,18,47,34,16][i],i<2?5:3.3,'linen')),'§2, §5')
item('mat_crab_carapace','Crab Carapace',A('M13 46 32 50 22 27 47 39 64 19 81 39 106 27 96 50 115 46 110 68 118 77 99 83 88 98 64 107 40 98 29 83 10 77 18 68Z','red',4.6)+P('M19 54 40 60 64 34 88 60 109 54 88 83 64 94 40 83Z','#e45a39')+sym(P('M23 57 37 60 33 42 52 49 43 70Z M34 78 55 89 43 88Z','#ffae58')+L('M22 72 41 79 54 95',rust,3)+C(43,55,3,iv))+P('M55 46 64 29 73 46 64 79Z','#ffcb72'),'§2, §5')
item('mat_shrine_iron_ingot','Shrine-Iron Ingot',rot(-20,A('M12 55 33 36 107 36 116 78 92 96 10 96Z','deep',5)+A('M12 55 33 36 107 36 86 56Z','linen',3)+P('M89 57 105 41 112 76 94 90Z','#506981')+P('M15 58 51 58 24 91 14 91Z',steel)+L('M17 58H85L92 91',iv,3)+L('M35 74 69 74M52 63 63 74 52 85 41 74Z',gold,3.4)),'§5')


group='Salvage'
item('junk_salt_worn_buckle','Salt-Worn Buckle',rot(31,A('M42 21 93 27 88 104 75 99 64 112 35 104Z','hide')+B(19,28,89,70,14,'copper',5)+B(33,42,61,42,5,'deep',4)+P('M40 46H87L48 61Z',navy)+L('M39 45 41 81M82 44 85 81',rust,6)+A('M57 22 68 22 69 69 62 79 56 64Z','iron',4)+L('M23 68V43Q23 33 37 33H46',iv,4)+P('M91 80 107 73 102 88 87 96Z M81 30 98 31 106 45 94 41Z','#6ba596')+riv(44,92,4)+'<path d="M75 91h15" stroke="#663a30" stroke-width="3"/>'),'§2')
item('junk_charred_bead','Charred Bead',rot(-26,cord('M14 62H115','red',12)+C(64,63,42,'coal',5)+P('M29 59 36 40 55 27 80 30 53 38 42 57Z','#ddc4ae')+P('M36 82 60 96 91 87 77 100 55 100Z','#873b30')+L('M42 94 53 77 39 69 46 52M77 29 72 46 87 59 86 83','#dc7043',5)+C(64,62,14,ink)+C(64,61,8,red)+L('M58 59H66','#f9b676',3)),'§2')
function link(x,y,r,col){let p='M-14 9V-10Q-14 -24 0 -24Q14 -24 14 -10V10Q14 24 0 24Q-14 24 -14 9Z';return at(x,y,L(p,ink,18)+L(p,col,10)+L('M-16 5V-9Q-16 -25 0 -26',iv,3),1,r)}
item('junk_censer_link','Censer Link',link(42,84,42,'copper')+link(85,43,42,'copper')+rot(42,L('M62 40V90',ink,20)+L('M62 40V90','iron',12)+L('M60 41V86',iv,3)+riv(62,65,5)),'§2')
item('junk_tide_etched_shard','Tide-Etched Shard',A('M20 100 31 51 43 59 63 24 105 12 99 54 67 99 41 115Z','deep',5)+P('M25 98 35 59 44 67 66 29 101 16 80 39 52 87Z','iron')+P('M100 22 95 52 65 95 43 108 66 67Z','#30617e')+L('M34 94Q43 72 63 69Q88 63 83 45Q80 35 69 45Q64 54 74 53M47 98 60 85 78 81','#8de3da',5)+L('M63 31 89 21',iv,3),'§2')
group='Quest bag & archive'
const wave=(x,y,s=1,co=iv)=>at(x,y,L('M-21 7Q-12 12 -3 1C12 -20 25 0 16 4Q10 7 9 0M-6 12Q2 2 8 9T24 8',co,4),s)
const loop=(x,y,sc=1)=>at(x,y,cord('M0 0C-38 -32 -9 -50 1 -27C7 -13 13 -15 16 -25','red',6),sc)
item('qitem_ferry_tag','Wooden Ferry Tag',rot(26,A('M39 44 52 29 76 29 92 44 91 115 37 115Z','copper',5)+P('M39 47 53 33H75L84 42H54L44 110H40Z','#ffe3a3')+L('M81 53 84 100M50 57 49 79',rust,2)+C(64,46,8,ink)+loop(64,42,.91)+P('M47 83 77 83 70 91 54 91ZM64 59V80H50ZM68 66 79 80H68Z','#4a2629')+L('M48 97H78',rust,3)+L('M43 110H87',iv,2)),'§1 Q1')
function box(lid='hide'){
 return A('M13 38 48 18 113 30 115 92 79 111 13 97Z','hide',5)+A('M13 38 48 18 113 30 78 50Z',lid,3)+A('M78 50 113 30 115 92 79 111Z','#78432e',3)+L('M34 28 100 40M14 61 79 72 113 53M17 80 79 91 111 73','#512c2a',2.5)
}
item('qitem_cargo_crate','Watermarked Cargo Crate',box('copper')+L('M20 46 72 103M17 93 72 55M84 101 107 42',ink,14)+L('M20 46 72 103M17 93 72 55M84 101 107 42','#e2a45f',8)+A('M12 36 78 47 114 28V41L78 59 12 48Z','copper',3)+A('M12 87 78 101 114 82V94L78 113 12 99Z','copper',3)+times(4,i=>riv([19,70,19,70][i],[43,52,94,105][i],3))+C(46,75,18,'pine',3)+wave(46,73,.58),'§1 S1')
item('qitem_indigo_cloth','Indigo Wave Cloth',rot(-16,A('M19 29H95Q108 32 104 49L98 91Q98 102 83 104H19L27 75Z','indigo',5)+A('M17 80H84Q108 90 92 103H18L11 93Z','deep',4)+P('M21 34H83Q67 39 83 72L28 76Z','#4266ae')+A('M17 31Q32 38 16 76L86 81Q91 39 105 34Q88 21 17 31Z','indigo',3)+L('M24 70 84 74M25 38 93 35',steel,3)+wave(56,53,1.2)+L('M18 91H81Q92 92 83 97H33',steel,4)),'§1 S2')
function bell(){
 return E(64,28,11,16,'copper',4)+E(64,25,4,7,ink)+C(64,103,10,'copper',4)+A('M18 90L27 76Q29 31 63 30Q99 30 101 76L110 90Q65 112 18 90Z','sun',5)+P('M32 73Q36 38 60 36L49 74Z',iv)+P('M80 46 95 76 100 87 70 91Z','#a8512e')+P('M21 91Q62 79 107 91Q70 107 21 91Z','#592c2b')+L('M23 81Q62 70 104 81',ink,5)+L('M25 84Q60 73 103 84',gold,3)+gem(64,59,9,'red')
}
item('qitem_offering_bell','Brass Offering Bell',rot(14,bell()+cord('M38 33Q63 23 88 32M82 30 105 16M81 31 110 37','red',7)),'§1 S3')
item('qitem_torn_page','Torn Ledger Page',rot(-11,A('M25 18 98 15 106 74 95 78 102 89 80 87 78 104 56 99 39 114 36 94 22 90Z','paper',5)+P('M29 22 92 20 41 92Z',iv)+L('M43 23 41 94','#c57254',3)+L('M53 36H86M54 48H77M53 60H85M53 72H64','#684036',4)+times(4,i=>C(32,32+i*15,2.7,rust))+seal(80,76,.92)+P('M31 90 39 91 39 103Z M63 95 75 84 76 99Z','#bf7744')),'§1 S4')
item('qitem_censer_shard','Spent Censer Shard',rot(16,A('M15 38 49 48 71 46 112 30 106 69 92 91 66 110 53 91 41 98 39 73 21 69Z','coal',5)+A('M15 28Q65 55 112 20L115 42Q77 73 12 49Z','copper',4)+L('M21 37 Q62 58 108 31',iv,3)+P('M26 57 46 64 47 83 57 76 69 102 62 103 51 88 44 92 41 70 24 66Z','#c08a54')+P('M86 59 103 50 90 80 76 90Z','#915936')+gem(72,72,10,'plum')+L('M34 30 29 18M52 32 59 14',slate,5)),'§1 S7')
function tassel(x,y,r,col='red',s=1){return at(x,y,A('M-6 0 6 0 15 33 3 29 0 37 -15 32Z',col,3.5)+L('M-3 11 -6 26M4 17 5 25',rust,2)+B(-10,-4,20,12,3,'copper',3),s,r)}
item('qitem_warden_cord','Braided Warden Cord',tassel(47,82,24)+tassel(78,76,-24,'copper')+cord('M48 86C99 63 105 19 70 19C44 19 16 41 37 66L80 83','red',16)+L('M42 76 51 67M77 53 89 59M77 39 90 33M63 26 60 15M50 27 40 22M39 45 25 43M43 59 31 66',gold,5)+A('M44 59 61 50 83 67 68 85 45 75Z','copper',4)+gem(63,68,11,'deep'),'§1 S8')
item('item_leaf_01','First Readable Leaf',rot(39,A('M64 5Q111 51 93 80L81 78 85 89 63 106 37 89 31 68 40 65 29 58Q35 28 64 5Z','linen',4.6)+P('M62 13Q39 43 47 81L61 96Z',iv)+P('M67 20 88 63 68 89Z','#c4d8db')+L('M63 118V32M62 67 43 49M64 83 78 66','#685647',3.8)+L('M71 46 79 51 71 56M47 68 55 76 51 81',rust,3)+seal(69,91,.6)),'§1 Q5')
group='Money & bag upgrades'
const coin=(f='copper')=>C(0,6,35,rust,4)+C(0,0,35,f,4)+C(0,0,26,'none',2.5,rust)+L('M-28 -12Q-19 -33 5 -30',iv,3.5)+B(-10,-10,20,20,2,ink,3,gold)+P('M-7 -6 5 -6 -7 5Z',rust)+times(4,i=>rot(i*90,P('M0 -24 4 -18 0 -14 -4 -18Z',rust),0,0))
item('coin','Coin',at(78,74,coin(),1,14)+at(49,47,coin('sun'),1.06,-18),'§2, §6')
item('boss_coin','Boss Coin',A('M64 9 101 24 117 63 101 100 64 118 27 100 11 63 27 24Z','sun',5)+C(64,63,41,'deep',4)+C(64,63,37,'none',2,gold)+at(64,60,at(-39,-39,bell(),.61))+sym(riv(20,64,3.8,'sun'))+gem(64,108,6,'sun')+gem(64,19,6,'sun'),'Brief · §2 reward')
const buckle=(x,y,s=1)=>at(x,y,B(-15,-12,30,24,5,'copper',3)+B(-9,-6,18,12,2,'hide',2)+L('M1 -9V2',gold,3),s)
const handle=(x,y,a=1)=>at(x,y,cord('M-23 15Q-25 -14 0 -14Q25 -14 23 15','hide',9),a)
item('bag_ferry_satchel','Ferry Satchel',rot(-9,handle(66,35)+B(16,34,97,74,13,'hide',5)+A('M16 39 23 31H102L112 38 106 66 64 83 21 65Z','copper',4)+P('M22 38H105L95 45H24Z','#ffd794')+L('M26 57 64 73 100 57',rust,3)+B(55,52,18,48,4,'hide',3)+buckle(64,76)+riv(30,89)+riv(99,89)),'§6 +3')
item('bag_cedar_pack','Cedar Pack',handle(64,28,.82)+sym(B(11,59,27,43,6,'hide',4))+B(23,27,82,86,12,'pine',5)+B(33,68,62,38,8,'hide',4)+B(17,25,94,29,12,'paper',4)+sym(B(30,21,13,42,3,'hide',3))+A('M32 71 97 71 91 85 64 93 35 83Z','copper',3)+buckle(64,88,.82)+L('M50 32H79',iv,4),'§6 +3')
item('bag_keepers_trunk',"Keeper’s Trunk",box()+A('M13 39Q16 18 47 17L103 25Q117 28 114 53L78 71 12 60Z','deep',4)+A('M13 39Q15 17 47 17L104 25 78 50Z','hide',3)+L('M26 100V37L49 20M67 106V44L93 26',ink,14)+L('M26 99V37L49 20M67 106V44L93 26','copper',8)+L('M15 60 79 71 111 54',gold,4)+B(34,55,24,28,5,'copper',4)+C(46,67,4,ink)+P('M45 65 50 76H42Z',ink)+riv(26,88)+riv(67,95),'§6 +3')


const theme=(t,g)=>t===1?['hide','iron',g?'#9d5035':'#416583','paper']:t===2?[g?'red':'blue',g?'copper':'iron',g?'#742036':'#203f72',g?'sun':'snow']:t===4?['blue','snow','#165380','iron']:['deep','sun',g?'#a23531':'#19778b','sun']
function helmet(t,g){
 const [f,m,b,z]=theme(t,g)
 if(!g&&t===1)return rot(-13,tassel(85,64,-9,'indigo',1.14)+A('M16 52 34 26 87 23 111 46 111 77 85 91 71 74 24 86Z','indigo',5)+A('M14 46 Q62 61 108 33L115 63Q60 93 16 76Z','blue',4)+P('M18 50Q54 63 107 38L109 46 50 65 18 59Z',iv)+A('M63 51 83 46 88 77 71 83Z','hide',3)+riv(76,63,5,'iron')+L('M21 69 47 69',steel,3))
 if(!g)return A('M14 39 39 66 64 57 89 66 114 39 104 87 64 106 24 87Z',f,5)+sym(A(t===3?'M61 72 11 21 15 59 41 75 11 64 24 86 59 89Z':'M61 76 13 43 23 71 47 78 27 79 58 90Z',m,4)+P('M53 75 18 43 28 62Z',iv)+riv(37,78,3.3))+ (t===3?sym(leaf(64,76,.88,-15,'snow',4)):leaf(64,80,.64,0,'iron'))+gem(64,80,16,g===false?'sea':m)
 let flap=A(t===1?'M31 50 16 83 27 99 45 91 48 51Z':'M29 50 8 91 36 105 48 64Z',f,4)+L('M22 77 40 86M17 87 35 96',m,4)
 return sym(flap)+A('M27 68Q30 31 64 29Q98 31 101 68L87 83 82 102 64 113 46 102 41 83Z','coal',4)+A('M20 68Q18 23 64 20Q110 23 108 68L64 78Z',f,5)+P('M28 56Q30 32 53 27L40 56Z','#ffcf8c')+sym(A('M41 80 56 84 64 78 64 111 42 100Z',m,3)+L('M51 89 52 98',ink,3))+A('M16 56 64 62 112 56 116 71 77 74 64 84 51 74 12 71Z',m,4)+P('M21 60 60 66 20 66Z',iv)+
 (t===1?B(57,19,14,45,6,'iron',3)+riv(64,67,6):sym(A(t===2?'M64 57 27 33 10 13 17 46 52 67Z':'M61 63 16 40 10 12 41 38 31 14 59 39Z',m,4)+P('M18 27 26 43 53 56Z',iv))+gem(64,52,16,t===2?'copper':'red'))+(t===3?gem(64,20,9,'sun'):'')
}
function jacket(t,g){
 const [f,m,b,z]=theme(t,g)
 const lower=g?'M33 55 95 55 106 104 88 111 68 107 64 97 60 107 40 111 22 104Z':'M32 52 94 54 100 110 62 101 30 112Z'
 const sleeve=g?'M40 23 19 30 11 58 25 69 41 63Z':'M44 20 23 29 9 72 30 80 43 51Z'
 const shoulder=t===1?'M43 24 24 26 11 43 13 54 41 50Z':t===2?'M46 24 23 22 6 46 10 59 46 49Z':'M47 23 25 21 8 9 15 35 6 55 43 50Z'
 let img=A(lower,f,4.5)+sym(A(sleeve,b,4)+L('M15 65 30 71',m,5))+
 A('M33 30 51 19 77 19 96 32 89 77 39 77Z',f,4)+A('M45 20 52 14 76 14 83 20 64 49Z',navy,4)+sym(P('M35 38 47 44 53 76 40 77Z M34 85 47 86 42 106 31 101Z',b))
 if(g){
 img+=times(3,i=>at(0,46+i*11,A('M37 -6 64 2 91 -6 90 4 64 12 38 4Z',t===1?'hide':i===1?b:f,2.4)+L('M40 -3 64 4 88 -3',t===1?'#eca769':m,2.6)))+
 sym(A(shoulder,m,4)+P('M17 42 25 31 38 31 37 45 15 49Z',b)+riv(28,39,3.5,m)+L('M31 94 55 99M44 90 43 104',m,3))+
 (t===1?L('M46 73 84 34',ink,12)+L('M46 73 84 34','copper',7):gem(64,52,12,t===4?'snow':'sun'))
 }else{
 img+=L('M42 24 65 46 85 24M85 25 40 73',ink,15)+L('M42 24 65 46 85 24M85 25 40 73',t===1?'paper':m,9)+L('M39 88 35 106 62 97 95 105',z,4)
 if(t!==1)img+=A(shoulder,m,4)+P('M16 44 31 29 43 29 36 44Z',b)+gem(28,39,6,t===4?'snow':'blue')
 if(t===3)img+=mirror(A(shoulder,m,4)+P('M16 44 31 29 43 29 36 44Z',b))
 }
 img+=A('M34 71 93 69 94 83 35 86Z',t===3?'red':'hide',3)+L('M39 75 88 73',gold,2.5)+(g?buckle(64,78,.8):cord('M39 80 90 78M74 78 67 99M74 80 87 96',m,4)+riv(74,78,6,m))
 if(t===4)img+=wave(65,94,.63)+sym(leaf(40,45,.52,-45,'snow',4))
 if(t===3)img+=L('M47 84 43 94 50 100 45 108M81 48 76 59 83 65',gold,3)
 return img
}
function glove(t,g){
 const [f,m,b,z]=theme(t,g)
 let hand=A('M36 79 23 63 18 43 33 24 70 18 94 27 104 44 91 60 98 83 69 104Z',t===1?'hide':b,4.5)+
 times(4,i=>at(29+i*17,[34,26,23,27][i],B(-8,0,18,30,6,g?m:f,3)+L('M-4 8 3 7',iv,3),1,[-12,-6,4,10][i]))+
 A('M88 73 99 47 89 36 56 48 64 61 79 55 65 80Z',f,4)+
 A('M35 68 83 63 98 105 26 105Z',f,4.5)
 hand+=g?A(t===1?'M39 70 82 69 88 96 32 96Z':t===2?'M33 63 62 74 88 60 93 94 62 105 31 92Z':'M27 53 46 73 63 56 75 75 99 50 91 96 62 109 30 97Z',m,4)+sym(riv(43,84,4))+gem(63,85,10,t===1?'hide':t===2?'red':'deep'):L('M35 76 87 90M33 88 86 72',ink,11)+L('M35 76 87 90M33 88 86 72',t===1?'paper':m,6)+(t>1?gem(63,83,10,t===2?'sea':'sun'):'')
 if(t===3)hand+=L('M32 44 45 36 55 46 64 36 77 40',gold,3)
 if(!g)hand+=A('M18 69 36 78 30 88 10 90Z',f,3)+L('M32 101H91',m,4)
 return rot(g?-19:17,g?hand:mirror(hand))
}
function boot(t,g){
 const [f,m,b,z]=theme(t,g)
 let piece=A('M40 23 96 22 87 70 99 95 90 110 66 107 59 101 45 109 10 102 11 86 40 64Z',g?f:'hide',5)+A('M12 91 43 96 65 89 96 87 98 101 84 108 67 105 61 98 43 108 10 101Z','coal',3.5)+
 P('M18 85 45 66 70 72 51 79 44 92Z','#bb673d')+L('M16 96 39 101 49 98','#dda361',3)
 if(g)piece+=A('M43 35 83 32 74 73 57 82 39 63Z',m,4)+P('M45 40 61 41 55 74 44 62Z',iv)+A('M10 89 14 80 36 69 47 86 43 96Z',m,3.5)+L('M15 84 32 75',iv,3)+riv(67,53,5,t===1?'hide':b)
 else piece+=A('M40 31H90L84 69 40 64Z',b,3)+L('M45 42 81 62M43 61 84 41',ink,11)+L('M45 42 81 62M43 61 84 41',t===1?'paper':m,7)+L('M28 75 35 89',z,6)
 piece+=A(t===3?'M31 11 61 24 106 12 94 41 57 45 34 36Z':t===2?'M30 20 102 15 92 38 60 45 34 37Z':'M33 18H99L94 38H36Z',f,4.5)+L('M38 24 63 28 93 22',m,4)+riv(81,30,4,m)
 if(t>1)piece+=leaf(83,72,t===3?.63:.42,48,m,5)+gem(83,73,7,z)
 if(t===3)piece+=L('M19 84 32 85 37 90 56 75',gold,3)
 return at(5,0,rot(9,piece))
}
const tiers=['','Driftwood','Cedar','Shrine-Iron']
for(let g of [true,false]){
 const role=g?'guardian':'duelist'
 group=g?'Guardian armor':'Duelist armor'
 for(let t=1;t<=3;t++)for(let [slot,draw,names] of [['helmet',helmet,['Cap','Kabuto','Crested Kabuto','Headband','Circlet','Open Crown']],['armor',jacket,['Guard','Bastion','Aegis','Skirmisher','Gale','Tempest']],['gloves',glove,['Bracers','Gauntlets','Fists','Wraps','Vambraces','Grips']],['boots',boot,['Greaves','Sabatons','Treads','Shin-Wraps','Tabi','Striders']]])
 item('arm_t'+t+'_'+role+'_'+slot,tiers[t]+' '+names[t-1+(g?0:3)],draw(t,g),'§6, §10, §14')
 item(g?'arm_sea_gate_bulwark':'arm_tidewalker_haori',g?'Sea-Gate Bulwark':'Tidewalker Haori',jacket(4,g),'§2 Bell Warden')
}


group='Weapons'
function pike(t){
 let metal=t===3?'sun':t===4?'snow':'iron',band=t===1?'hide':t===4?'sea':'copper'
 let blade=['','M64 -4 82 38 73 70 55 70 46 38Z','M64 -3 75 22 88 43 69 75 55 75 42 43 53 21Z','M64 -4 82 14 76 26 88 42 70 72 54 72 42 42 52 26 46 14Z','M64 -4 77 36 72 73 56 73 51 36Z'][t]
 return rot(-37,B(56,65,16,65,3,'hide',4)+L('M60 88V126',gold,2)+A(blade,metal,5)+P('M64 4 63 64 51 40Z',iv)+P('M65 20 76 40 65 66Z',t===4?'#337aaa':navy)+sym(A(t===1?'M56 60 39 51 42 63 58 76Z':t===2?'M57 59 29 30 31 56 54 76Z':t===3?'M57 58 32 60 26 22 43 40 40 50 56 49Z':'M57 68Q12 51 40 13Q28 47 58 50Z',t===3?'red':band,4))+
 B(50,71,28,17,2,band,4)+L('M55 77H74',iv,3)+(t>1?gem(64,62,11,t===4?'sea':'sun'):riv(64,63,5,'iron'))+
 (t===3?L('M62 3 60 23 70 34 62 54',gold,3.4):''))
}
function swords(t){
 let metal=t===4?'snow':'iron',f=t===1?'hide':t===4?'blue':'copper'
 let sword=B(57,83,14,44,4,f,4)+L('M60 99 68 104M60 109 68 114',iv,2.5)+A(['','M51 82 51 22 64 -1 77 22 77 82Z','M50 78 56 20 72 -3 79 31 74 50 78 75Z','M46 83 44 46 52 41 42 34 46 13 76 -2 83 30 75 82Z','M57 85 44 41 64 -3 84 41 71 85Z'][t],metal,4)+P('M64 10 63 77 53 73 56 27Z',iv)+P('M66 23 74 37 69 78 65 78Z',t===4?'#396e9d':'#48546c')+A(t===1?'M36 78H92V90H36Z':t===2?'M32 70 64 79 96 70 90 87 64 94 38 87Z':t===3?'M28 70 51 78 65 68 75 78 99 70 91 90H36Z':'M32 62 59 78 64 69 69 78 96 62 88 87 64 94 40 87Z',f,4)+gem(64,84,8,t===4?'sea':t===1?'iron':'sun')
 if(t===3)sword+=L('M52 14 63 34 58 51 73 67',gold,4)
 if(t===4)sword+=L('M48 39 63 51 79 36M57 56 65 63 74 52',iv,3)
 return rot(-39,sword)+rot(39,sword)
}
for(let i of [1,2,4,3])item(i===4?'wpn_tidecrest_pike':'wpn_t'+i+'_pike',['','Weathered Pike','Dawnbell Pike','Shrine-Iron Pike','Tidecrest Pike'][i],pike(i),'§2, §6, §9')
for(let i of [1,2,4,3])item(i===4?'wpn_frostleaf':'wpn_t'+i+'_twin_blades',['','Plain Twin Blades','First Light Twins','Shrine-Iron Twins','Frostleaf Twin Blades'][i],swords(i),'§2, §6')
group='Secondary'
for(let t=1;t<=3;t++){
 let shape=t===1?'M64 12 109 30Q110 87 64 117Q18 87 19 30Z':t===2?'M64 10 84 23 113 19 104 75 64 117 24 75 15 19 44 23Z':'M64 6 84 28 113 13 107 60 115 62 95 90 64 118 33 90 13 62 21 60 15 13 44 28Z'
 let f=t===1?'iron':t===2?'copper':'sun'
 let s=A(shape,f,5)+at(64,63,at(-64,-63,A(shape,t===1?'hide':t===2?'red':'deep',4)),.79)
 if(t===1)s+=L('M45 37V78M64 29V99M82 36V78',rust,3)+C(64,60,21,'iron',4)+C(64,60,13,'deep',2)+riv(64,60,9,'iron')
 else s+=sym(A(t===2?'M57 61 26 39 33 62 53 72Z':'M62 64 25 36 31 58 51 66 29 62 42 77 59 84Z',t===2?'iron':'sun',3))+gem(64,61,24,t===2?'iron':'copper')+(t===3?gem(64,61,12,'red'):'')
 item('sec_t'+t+'_kite',['','Weathered Kite','Dawnbell Kite','Shrine-Iron Kite'][t],s+sym(riv(28,34,3.7,f)),'§6, §9')
}
item('sec_t1_driftwood_knot','Driftwood Knot',tassel(64,83,0,'blue',.92)+cord('M64 71C5 67 23 23 64 48C105 23 123 67 64 71C20 108 12 48 65 55C116 48 106 108 64 71','copper',10)+cord('M64 52Q33 15 64 12Q95 15 64 52','hide',8)+gem(64,59,15,'pine'),'§6')
item('sec_t2_cedar_seal','Cedar Seal',tassel(61,88,-7,'red',.82)+A('M28 34 64 16 100 34 97 92 31 92Z','copper',4)+B(39,39,50,43,5,'red',3)+L('M47 48H79M51 55H77M55 50V74M72 50V74',iv,4)+loop(64,30,.55)+riv(64,30),'§6')
item('sec_t3_talisman','Shrine-Iron Talisman',tassel(64,83,0,'indigo',.94)+A('M64 9 104 48 95 78 64 98 33 78 24 48Z','sun',5)+A('M64 22 92 50 84 72 64 85 44 72 36 50Z','deep',3)+leaf(64,71,.75,15,'snow')+sym(riv(33,53,4)),'§6')
group='Wardrobe'
function cape(f,m,coat=false){
 return A(coat?'M22 34 48 19 80 19 106 34 114 78 97 86 87 64 99 109 66 103 64 85 59 105 29 111 38 64 30 86 12 78Z':'M33 35 52 27 77 27 92 35Q89 63 113 103L80 100 63 113 44 100 15 103Q38 63 33 35Z',f,5)+sym(P('M46 53 34 99 51 95 59 53Z',navy))+A('M25 42Q20 11 63 14Q103 10 105 42L65 62Z',m,4)+P('M34 30 53 22H85L71 29 64 47Z',navy)+L('M31 41 64 56 97 41',iv,3)+gem(64,55,10,'sun')+(coat?L('M40 72H89M61 66 47 103',m,6):leaf(65,96,.49,22,'paper'))
}
item('cos_pine_cape','Pine Cape',cape('pine','moss'),'§7, §11, §14')
item('cos_ferry_hat','Ferry Hat',rot(-13,A('M21 79 29 36 50 24 92 22 105 68 115 83 55 103 17 95Z','indigo',5)+A('M23 65 103 56 107 74 19 86Z','copper',4)+A('M18 84 106 71Q91 109 12 95Z','blue',4)+leaf(82,65,.85,29,'paper')+seal(83,68,.82)),'§14')
item('cos_woven_rain_kasa','Woven Rain Kasa',rot(-12,cord('M35 72Q64 142 91 69','red',5)+E(64,76,54,17,'hide',4)+A('M9 74 35 47 65 24 97 47 119 74Q71 94 9 74Z','paper',5)+times(7,k=>L('M64 31L'+(21+k*14)+' '+(74+Math.min(k,6-k)*2),rust,2.3))+L('M27 60 Q60 72 101 60M47 43Q65 47 81 43',rust,3)+B(54,22,21,11,4,'copper',3)),'§6, §14')
item('cos_dockworker_mantle','Dockworker Mantle',cape('blue','hide')+wave(65,83,.9)+L('M24 88 42 91M88 91 105 88',iv,4),'§6')
item('cos_shrine_keepers_coat',"Shrine-Keeper’s Coat",cape('linen','red',true)+tassel(79,72,9,'red',.85),'§6')
item('cos_dusk_outfit','Dusk Outfit',cape('plum','indigo',true)+sym(leaf(43,63,.57,-53,'paper',3))+gem(64,72,9,'sun'),'§2, §14')
item('cos_seam_weapon_skin','Seam Weapon Skin',rot(-37,B(57,76,14,53,4,'hide',4)+A('M44 82 43 26 64 -3 85 26 84 82Z','deep',5)+P('M64 3 52 35 51 76 46 76 46 29Z',iv)+L('M64 5 58 30 70 45 59 72M70 45 81 36',gold,5)+A('M31 72 64 81 97 72 91 91H37Z','sun',4)+gem(64,85,11,'red')),'§2')
group='Later boss rewards'
item('arm_boss_2_helmet','Lantern Abbot · Helmet',helmet(3,false)+A('M39 35 64 16 89 35 83 63 64 77 45 63Z','red',4)+L('M48 40H80M51 55H77',gold,3)+gem(64,45,11,'paper'),'§2 framework')
item('arm_boss_3_gloves','Many-Masked · Gloves',glove(3,false)+rot(17,A('M33 54 61 44 92 54 86 83 63 97 41 86Z','linen',4)+sym(P('M40 60 59 68 55 76 45 72Z',ink))+gem(64,80,6,'red')),'§2 framework')


group='Rarity & quest overlays'
const rarity=['blank','verdant','amber','crimson','gilded']
const accents=['#F2F2F2','#5CC975','#F09A3E','#E04452','#F5C84B']
const badge=(i)=>at(111,17,rot(42,A('M0 -21Q30 0 0 21Q-30 0 0 -21Z',accents[i],5)+P('M-1 -15Q-16 0 -1 14Z',iv)+P('M1 -9 1 14 9 0Z','#442e39')+L('M-2 10 6 -2',ink,2),0,0),.73)
const plate='M15 5H113L123 15V113L113 123H15L5 113V15Z'
function frame(i){
 const a=accents[i]
 let trim=L(plate,ink,9)+L(plate,i===0?'iron':i===1?'pine':'copper',5)+L('M17 4H108M4 18V108',iv,1.6)+L('M11 43V20L20 11H52M117 83V108L108 117H74',ink,4)+L('M11 43V20L20 11H52M117 83V108L108 117H74',a,2.3)
 const tip=A('M3 24V13L13 3H24L19 11 11 19Z',i===0?'iron':'copper',2.6)+riv(11,11,3,i===0?'iron':'copper')
 let crest=at(14,114,A('M-11 -21 -4 -11 11 4 20 11 -2 11 -11 2Z',i===0?'iron':'copper',3)+gem(0,0,6,a))
 if(i>=1)crest+=P('M5 65 12 96 23 105 32 117 63 123 29 124 6 101Z',a,2,ink)
 if(i===2)crest+=A('M13 77 25 95 24 103 16 98Z M26 104 33 104 51 115 32 112Z',a,2.2)
 return trim+tip+rot(180,tip)+at(0,128,at(0,-128,crest),.82)+badge(i)+times(i+1,j=>gem(65+(j-i/2)*11,6,3.75,a))
}
;['common','uncommon','rare'].forEach((s,i)=>item('frame_'+s,s[0].toUpperCase()+s.slice(1)+' · '+rarity[i],frame(i),'Brief','frame'))
item('marker_quest','Quest marker',at(2,1,A('M3 4H34V31L18 44 3 31Z','sun',4)+A('M7 8H30V29L18 38 7 29Z','#92293a',1.8)+P('M14 11H23L21 24H16Z',iv)+C(18.5,29,3.3,iv)),'Brief','marker')
for(let i=0;i<5;i++)item('leaf_'+rarity[i],rarity[i][0].toUpperCase()+rarity[i].slice(1)+' leaf',badge(i),'§2, §14','badge')


async function render(){
 const cols=10,pitch=136,pad=4,canvas={width:cols*pitch,height:Math.ceil(rows.length/cols)*pitch,channels:4,background:'#00000000'}
 const layers=[],data=[]
 const seen=new Set()
 for (let size of [128,64])fs.mkdirSync('png/'+size,{recursive:true})
 for(let i=0;i<rows.length;i++){
  let {body,...info}=rows[i],{id}=info
  if(seen.has(id))throw Error('duplicate '+id);seen.add(id)
  let svg='<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 128 128" stroke-linejoin="round" stroke-linecap="round">'+defs+(info.kind==='frame'?at(64,64,at(-64,-64,body),.974):body)+'</svg>'
  const x=(i%cols)*pitch+pad,y=Math.floor(i/cols)*pitch+pad
  for(let size of [128,64]){
   let path='png/'+size+'/'+id+'.png'
   let out=await sharp(Buffer.from(svg)).resize(size,size,{kernel:'lanczos3'}).ensureAlpha().png().toBuffer()
   fs.writeFileSync(path,out);info['png'+size]=path
   if(size===128)layers.push({input:out,left:x,top:y})
  }
  data.push({...info,x,y,w:128,h:128})
 }
 await sharp({create:canvas}).composite(layers).png().toFile('atlas.png')
 const header=Object.keys(data[0])
 fs.writeFileSync('items.csv','\uFEFF'+[header,...data.map(x=>Object.values(x))].map(line=>line.map(v=>'"'+String(v).replaceAll('"','""')+'"').join(',')).join('\r\n')+'\r\n')
 fs.writeFileSync('atlas.json',JSON.stringify({atlas:'atlas.png',width:canvas.width,height:canvas.height,pitch,pad,entries:data},null,2))
 if(fs.existsSync("source/gallery.in"))fs.writeFileSync("gallery.html",fs.readFileSync('source/gallery.in','utf8').replace('/*MANIFEST*/',JSON.stringify(data)))
 console.log(data.length,data.filter(x=>x.kind==='item').length,canvas,seen.size,ids.filter(x=>!seen.has(x)))
}
render().catch(e=>{console.error(e);process.exitCode=1})

