"""Create the offline room gallery and matched maxima from renderer output."""
import csv, json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
def read(tag):
    with (root/'shots'/f'{tag}.csv').open(encoding='utf-8-sig') as f:
        return list(csv.DictReader(f))
empty_walk=read('continuous_before')
rooms=json.loads((root/'source/rooms.json').read_text())
before,after,travel=map(read,['before','living','continuous'])
assert len(before)==len(after)==2668
assert all(all(x[k]==y[k] for k in ('room','group','zoom','x','z','test')) for x,y in zip(before,after))
assert len([x for x in travel if x['test']=='hold'])==240
assert len(empty_walk)==len(travel)==3079
assert all(all(x[k]==y[k] for k in ('room','frame','x','z','test')) for x,y in zip(empty_walk,travel))
def stats(rows):
    return [max(int(x[k]) for x in rows) for k in ['draws','primitives']]
def fmt(pair):
    return f'{pair[0]} / {pair[1]:,}'
blocks=[]
with (root/'shots/summary.csv').open('w',newline='') as f:
    w=csv.writer(f)
    w.writerow(['room','max_enemies','baseline_draws','baseline_primitives','living_draws','living_primitives','room_grid_draws','room_grid_primitives','walk_draws','walk_primitives'])
    for i,q in enumerate(rooms,1):
        name='R'+str(i)
        a,b,c=([x for x in data if x['room']==name] for data in (before,after,travel))
        grid=[x for x in b if x['test']=='grid']
        a.extend(x for x in empty_walk if x["room"]==name)
        b.extend(c)
        values=[name,[3,4,4,6,7,0,1][i-1]]+stats(a)+stats(b)+stats(grid)+stats(c)
        print(*values)
        w.writerow(values)
        blocks.append(f'<tr><td>{i} · {q[0]}</td><td>{fmt(stats(a))}</td><td>{fmt(stats(b))}</td></tr>')
def card(tag,title):
    assert (root/'shots'/f'{tag}.png').exists()
    return f'<a href="shots/{tag}.png"><img loading="lazy" width="1920" height="1080" src="shots/{tag}.png" alt="{title}">{title}</a>'
shots=[]
for row in read('views'):
    tag=row['tag']
    if not tag.startswith('R'):continue
    i=int(tag[1])
    group=' · Group '+tag[-1] if i in [1,3,4] else ''
    shots.append(card(tag,f"{i} &nbsp; {rooms[i-1][0]}{group}"))
for tag,label in [('Slam','Warden · 1.02 s wind-up'),('Impact','Warden · 1.20 s contact')]:
    shots.append(card(tag,label))
walk=[card(f'tour{n}',f'Following the Ward · {n/60:.1f} s') for n in [174,830,1420,2380]]
html="""<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Living Tide Cave · Hakuyō</title>
<style>body{max-width:1170px;margin:4% auto;padding:0 5%;background:#111f2a;color:#f4e5cd;font:16px/1.6 system-ui}small{color:#9eddd6;letter-spacing:.22em}h1,h2{font-family:Georgia,serif;font-weight:400;margin:.5em 0}h1{font-size:clamp(32px,5vw,65px)}h2{font-size:30px}section{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(430px,100%),1fr));gap:28px 18px;margin:24px 0}img{display:block;width:100%;height:auto;margin-bottom:6px;border-radius:5px}a{color:#e3d4bc;text-decoration:none}a:hover{color:#87fff2}p{color:#a8bec9}table{width:100%;font-size:clamp(12px,2vw,16px);border-collapse:collapse}td,th{text-align:left;border-bottom:1px solid #385265;padding:8px 0}td:last-child{color:#92e5ce}</style>
<small>HAKUYŌ &nbsp; / &nbsp; ASTRA 19</small><h1>Living Tide Cave</h1>
<p>Seven rooms with Shiori · 160.9 m from the landing to the exit · Select a view to see it at full resolution.</p>
<section>STILLS</section><h2>Along the path</h2><section>TRAVEL</section>
<h2>Room and approach peaks</h2><p>Draw calls / primitives. The left measurement includes the cave and Ward. The right adds Shiori and the encounters. Each side uses the same 5,747 frames, including a continuous walk.</p>
<table><tr><th>Room</th><th>Before</th><th>Living</th></tr>ROWS</table>
<p>Use Tab to change groups, T for the guided walk and B for the Bell Slam preview.</p></html>"""
(root/'Gallery.html').write_text(html.replace('STILLS',''.join(shots)).replace('TRAVEL',''.join(walk)).replace('ROWS',''.join(blocks)),encoding='utf8')
print('tour',len(travel),stats(travel))
