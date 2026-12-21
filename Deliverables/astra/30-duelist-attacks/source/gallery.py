from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[1]
out=root/'gallery';out.mkdir(exist_ok=True)
titles=['Combo','Crystal Flurry','Passing Cut','Blade Spiral']
for i,name in enumerate(['Combo','Flurry','Passing','Spiral']):
 frames=sorted((root/'preview'/'shots').glob(f'{i}-*.png'))
 assert len(frames)==[39,34,23,24][i],(name,len(frames))
 images=[]
 for f in frames:
  im=Image.open(f).convert('RGB')
  im.thumbnail((864,448),Image.Resampling.LANCZOS)
  images.append(im.quantize(colors=250,method=Image.Quantize.FASTOCTREE,dither=Image.Dither.NONE))
 dur=[round(100*(n+1)/15)*10-round(100*n/15)*10 for n in range(len(images))]
 dur[-1]=420
 p=out/(name+'.gif')
 images[0].save(p,save_all=True,append_images=images[1:],duration=dur,loop=0,disposal=1,optimize=True)
 with Image.open(p) as x:
  print(p.name,len(images),x.n_frames,p.stat().st_size)
  assert x.n_frames>=len(images)-1
  x.seek(x.n_frames-1);x.load()
links=['combo','cross','passing-cut','spin']
html="""<!doctype html><html lang=en><meta charset=utf-8><meta name=viewport content="width=device-width, initial-scale=1">
<title>Duelist • Movement review</title><style>body{margin:4vw auto;background:#111b26;color:#dae8f5;font:17px/1.5 system-ui;max-width:1080px;padding:0 16px}img{display:block;width:100%;max-width:100%;margin:1em auto}a{color:#80f4e5}h1,h2{color:#fff2cc}summary{cursor:pointer;color:#80f4e5}section{padding:1em 0;border-top:1px solid #365460}small{letter-spacing:3px;color:#80f4e5}nav{margin-bottom:2em}a{padding-right:20px}</style><small>HAKUYŌ &nbsp; / &nbsp; ASTRA 30</small>
<h1>Duelist movement review</h1><p>Current main on the left. Proposed motion on the right. Watch the shoulders, knee bend and blade height at half speed. Open each archive below for the earlier pack 10 render. Its timing and effects differ from the live library.</p><nav>""" + ''.join(f'<a href="#m{i}">{t}</a>' for i,t in enumerate(titles))+'</nav>'
for i,k in enumerate(['Combo','Flurry','Passing','Spiral']):
 html+=f'<section id=m{i}><h2>{titles[i]}</h2><img src="{k}.gif" alt="Current and revised {titles[i]}"><details><summary>Earlier concept preview · pack 10</summary><img loading=lazy src="../../10-duelist-anim/{links[i]}.gif" alt="Archived {titles[i]}"></details></section>'
(out/'index.html').write_text(html,encoding="utf-8")

