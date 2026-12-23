"""qa/*.csv -> qa/numbers.json (tables for gallery.html) and a printed summary. System Python."""
import csv, glob, json, os, re, struct, collections
P = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.chdir(P)
def rows(f): return list(csv.DictReader(open(f)))
def stat(us):
    us = sorted(us); return len(us)*1e6/sum(us), 1e6/us[int(len(us)*.99)]
import random
KEY = {}; random.seed(1); NAME = {k: v['name'] for k, v in json.load(open('stage/npcs/npcs.json', encoding='utf8')).items()}; VIEW = dict(ISO='Top-down', OTS='Behind hero'); T = []
for q in ('low', 'high'):
    if not os.path.exists(f'qa/ab-{q}.csv'): continue
    R = rows(f'qa/ab-{q}.csv'); t = []; pk = []
    for view in ('ISO', 'OTS'):
        B = collections.defaultdict(lambda: collections.defaultdict(list)); P = collections.defaultdict(int); D = collections.defaultdict(int)
        for i, r in enumerate(x for x in R if x['view'] == view):
            B[r['pass'], i//36][r['who']].append((int(r['us']), int(r['primitives']))); P[r['who']] = max(P[r['who']], int(r['primitives'])); D[r['who']] = max(D[r['who']], int(r['draws']))
        seen = [k for k, v in B.items() if max(p for _, p in v['new']) > max(p for _, p in v['none'])+300 or max(p for _, p in v['old']) > max(p for _, p in v['none'])+300]
        for name, ks in (('Whole road', list(B)), ('Townsfolk on screen', seen)):
            us = {w: [u for k in ks for u, _ in B[k][w]] for w in ('old', 'none', 'new')}; s = {w: stat(v) for w, v in us.items()}
            tot = {w: [sum(u for u, _ in B[k][w]) for k in ks] for w in us}; n = len(ks); spots = sorted({k[1] for k in ks}); at = {b: [i for i, k in enumerate(ks) if k[1] == b] for b in spots}; d = (sum(tot['old'])/sum(tot['new'])-1)*100
            boot = sorted((lambda ix: (sum(tot['old'][i] for i in ix)/sum(tot['new'][i] for i in ix)-1)*100)([i for _ in spots for i in at[random.choice(spots)]]) for _ in range(2000)); lo, hi = boot[50], boot[1949]   # laps past one place are not separate evidence
            base = (sum(tot['none'])/sum(tot['new'])-1)*100
            print(q, view, name, f"stretches {n} old {s['old'][0]:.1f} none {s['none'][0]:.1f} new {s['new'][0]:.1f}  vs old {d:+.1f}% [{lo:+.1f} {hi:+.1f}]  vs none {base:+.1f}%  1% old {s['old'][1]:.0f} new {s['new'][1]:.0f}")
            KEY[q, view, name] = d
            t.append([VIEW[view], name, f"{s['old'][0]:.0f}", f"{s['new'][0]:.0f}", f"{d:+.1f}%", f"{lo:+.1f}% to {hi:+.1f}%", f"{s['none'][0]:.0f} ({base:+.1f}%)", f"{s['old'][1]:.0f} / {s['new'][1]:.0f}"])
        pk.append([VIEW[view]]+[f"{P[w]:,} ({D[w]} draws)" for w in ('old', 'new', 'none')])
    T.append((f'FPS on {q.capitalize()}, no cap, 1080p window', ['Camera', 'Stretch', '42b before', 'With Pack 43', 'Change', '95% range', 'Empty map (cost against it)', 'Slowest 1%, before / after'], t))
    T.append((f'Busiest view on the road, {q.capitalize()} (primitives)', ['Camera', '42b before', 'With Pack 43', 'No townsfolk'], pk)); print(pk)
if os.path.exists('qa/stand-low.csv'):
    R = rows('qa/stand-low.csv'); t = []; med = lambda v: sorted(v)[len(v)//2]
    for view in ('ISO', 'OTS'):
        for spot in dict.fromkeys(r['spot'] for r in R):
            m = {w: [int(r['us']) for r in R if r['view'] == view and r['spot'] == spot and r['who'] == w] for w in ('old', 'none', 'new')}
            rounds = {w: collections.defaultdict(list) for w in m}
            for r in R:
                if r['view'] == view and r['spot'] == spot: rounds[r['who']][r['round']].append(int(r['us']))
            g = sorted(med(rounds['old'][k])/med(rounds['new'][k])-1 for k in rounds['new']); e = sorted(med(rounds['none'][k])/med(rounds['new'][k])-1 for k in rounds['new'])
            KEY['stand', view, spot] = med(g)*100
            t.append([VIEW[view], NAME.get(spot, 'Middle of the Landing'), f"{1e6/med(m['old']):.0f}", f"{1e6/med(m['new']):.0f}", f"{med(g)*100:+.1f}%", f"{g[len(g)//4]*100:+.1f}% to {g[-len(g)//4]*100:+.1f}%", f"{1e6/med(m['none']):.0f} ({med(e)*100:+.1f}%)"]); print('stand', t[-1])
    T.append(('Standing 2 m from each person, Low, no cap', ['Camera', 'Beside', '42b before', 'With Pack 43', 'Change', 'Middle half of rounds', 'Empty map (cost against it)'], t))
c = rows('qa/npc_count.csv') if os.path.exists('qa/npc_count.csv') else []; t = []
for q in ('Low', 'High'):
    for view in ('ISO', 'OTS'):
        r = [x for x in c if x['quality'] == q and x['view'] == view]
        if not r: continue
        b = max(r, key=lambda x: int(x['added'])); p = max(r, key=lambda x: int(x['with'])); dd = max(int(x['draws_with'])-int(x['draws_without']) for x in r)
        KEY['add', q, view] = int(b['added'])
        t.append([q, VIEW[view], f"{int(b['added']):,}", b['spot'].rstrip(' 0123456789').capitalize() if not re.match(r'm\d', b['spot']) else 'Road '+b['spot'][1:]+' m', str(dd), f"{int(p['with']):,}"]); print('added', t[-1], 'of', len(r))
if t: T.append(('Primitives the townsfolk add in the worst view', ['Preset', 'Camera', 'Most added', 'Where', 'Most draws added', 'Busiest view in total'], t))
def tris(f):
    b = open(f, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20+n]); o = {}
    for m in j['meshes']: o[m['name']] = sum(j['accessors'][p['indices']]['count']//3 for p in m['primitives'])
    return o
TR = {}
for n in json.load(open('stage/npcs/npcs.json', encoding='utf8')):
    o = tris(f'stage/npcs/{n}.glb'); v = sorted(o.values()); TR[n] = [v[-1], v[0], sum(tris(f'stage/npcs/{n}_set.glb').values())]
print(TR)
h = ''.join(f'<h3>{a}</h3><div class="scroll"><table><thead><tr>'+''.join(f'<th>{x}</th>' for x in b)+'</tr></thead><tbody>'+''.join('<tr>'+''.join(f'<td>{x}</td>' for x in r)+'</tr>' for r in t)+'</tbody></table></div>' for a, b, t in T)
k = KEY.get; v = ''
if ('low', 'ISO', 'Whole road') in KEY and ('add', 'Low', 'OTS') in KEY:
    top = {q: max(k(('add', q, 'ISO')), k(('add', q, 'OTS'))) for q in ('Low', 'High')}; st = {x: y for x, y in KEY.items() if x[0] == 'stand'}
    v = f"""<p class="about"><b>Primitives:</b> the townsfolk add at most {top['Low']:,} on Low and {top['High']:,} on High in any tested view. The limit is 8,000.</p>
<p class="about"><b>FPS on Low, whole road:</b> {k(('low', 'ISO', 'Whole road')):+.1f}% top-down and {k(('low', 'OTS', 'Whole road')):+.1f}% behind the hero, against 42b as shipped with its own residents. The limit is 5%. Where townsfolk are on screen it is {k(('low', 'ISO', 'Townsfolk on screen')):+.1f}% and {k(('low', 'OTS', 'Townsfolk on screen')):+.1f}%.</p>"""
    if st:
        w = min(st, key=st.get); v += f"""<p class="about"><b>Standing beside someone on Low</b> is the heaviest case, and the road walk does not cover it. The worst spot is {NAME.get(w[2], 'the middle of the Landing')}, {VIEW[w[1]].lower()}: {st[w]:+.1f}% against 42b. {sum(x < -5 for x in st.values())} of {len(st)} standing views lose more than 5%.</p>"""
    v += """<p class="about">Each 4.2 m of road was walked three times back to back (42b's residents, nobody, Pack 43), in rotating order over three laps, so other programs on the PC slow all three alike.</p>"""
json.dump(dict(verdict=v, html=h, tris=TR), open('qa/numbers.json', 'w', encoding='utf8'), indent=1)
