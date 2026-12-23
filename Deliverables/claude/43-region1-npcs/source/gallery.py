"""Clips -> media/*.webp, csv -> numbers, everything -> ../gallery.html. Run with system Python from any folder."""
import csv, glob, html, json, os
from PIL import Image
P = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.chdir(P); os.makedirs('media', exist_ok=True)
info = json.load(open('stage/npcs/npcs.json', encoding='utf8'))
ABOUT = dict(
    haru=("Bag upgrades and Tier 3 reforge", "Scorched apron, round spectacles, iron-grey topknot. Two blows, then he lifts the glowing bar with his tongs and turns it over. The ferry ledger lies open beside the anvil.", "Topknot, brown apron, glowing forge"),
    daikichi=("General shopkeeper", "The roundest, reddest person on the island. Moves the jade bottle along the counter, steps back to admire it, and moves it back.", "Red and white awning, wide round body"),
    sachi=("Side quests S3, S6", "Orange headscarf and a real see-through net on her arm. Lifts the edge, passes the shuttle, pulls the twine tight.", "Orange headscarf, net frame"),
    ren=("Side quest S1", "Windswept ponytail and ivory headband. Stands his chisel on the gunwale, strikes it twice, then moves it along. It hangs at his belt when he rests.", "High ponytail, half-built skiff"),
    yuzu=("Side quest S2", "Smallest of them all, with a sprout of hair in a yellow bow. Shakes a cloth out of her basket and inspects it. Hops when she waves.", "Child height, yellow bow, washing line"),
    issei=("Side quests S7, S8", "Straw rain cape and ochre headband. Swings his harbour lantern twice towards the sea, then waits for an answer with a fist on his hip.", "Straw cape, amber lantern, red pennant"),
    shiori=("Tide Cave entry, Easy or Hard", "Ivory hood from the approved concept. Raises the jade leaf above her head, where it grows and spins, then calls it back.", "White hood, one jade and one red lantern"))
CLIPS = {'idle': 'Idle', 'talk': 'Talk', 'greet': 'Greeting'}
def webp(n, c):
    fs = sorted(glob.glob(f'qa/film/{n}/{c}_*.jpg')); out = f'media/{n}-{c}.webp'
    if fs and (not os.path.exists(out) or os.path.getmtime(out) < os.path.getmtime(fs[-1])):
        im = [Image.open(f).convert('RGB') for f in fs]; im[0].save(out, save_all=True, append_images=im[1:], duration=83, loop=0, quality=80, method=4)
    return out
for n in info:   # closer crops for the page, full pictures behind the link
    for m, box in (('iso', (420, 110, 1476, 704)), ('ots', (432, 170, 1488, 764))):
        im = Image.open(f'shots/{n}-{m}.png').convert('RGB'); im.save(f'media/{n}-{m}.jpg', quality=90); im.crop(box).save(f'media/{n}-{m}-close.jpg', quality=90)
if os.path.exists('shots/cover-2.png'): Image.open('shots/cover-2.png').convert('RGB').save('media/landing.jpg', quality=90)
def table(rows, head):
    return '<div class="scroll"><table><thead><tr>'+''.join(f'<th>{h}</th>' for h in head)+'</tr></thead><tbody>'+''.join('<tr>'+''.join(f'<td>{c}</td>' for c in r)+'</tr>' for r in rows)+'</tbody></table></div>'
N = json.load(open('qa/numbers.json', encoding='utf8')) if os.path.exists('qa/numbers.json') else {}
cards = ''
for i, (n, d) in enumerate(info.items()):
    job, text, tell = ABOUT[n]; act = d['action']; clips = list(CLIPS.items())+[(act, act.replace('_', ' ').capitalize())]
    cards += f'''<section class="npc" id="{n}"><header><h2>{d['name']}</h2><p class="job">{d['role'].replace('  ', ' ')}<span>{job}</span></p></header>
<p class="about">{text}</p>
<div class="views"><figure><a href="media/{n}-iso.jpg"><img loading="lazy" src="media/{n}-iso-close.jpg" alt="{d['name']} from the top-down camera"></a><figcaption>Top-down camera</figcaption></figure>
<figure><a href="media/{n}-ots.jpg"><img loading="lazy" src="media/{n}-ots-close.jpg" alt="{d['name']} from behind the hero"></a><figcaption>Behind the hero</figcaption></figure></div>
<div class="clips">'''+''.join(f'<figure><img loading="lazy" src="{webp(n, c)}" alt="{d["name"]}: {t}"><figcaption>{t}</figcaption></figure>' for c, t in clips)+f'''</div>
<dl><div><dt>Recognised by</dt><dd>{tell}</dd></div><div><dt>Height</dt><dd>{d['height']:.2f} m</dd></div><div><dt>Triangles near / far</dt><dd>{N.get('tris', {}).get(n, ['?', '?', '?'])[0]} / {N.get('tris', {}).get(n, ['?', '?', '?'])[1]}</dd></div><div><dt>Set piece</dt><dd>{N.get('tris', {}).get(n, ['?', '?', '?'])[2]} triangles</dd></div><div><dt>Spot</dt><dd>{d['code'] if d['code'] != 'NEW' else 'New, proposed'} ({d['pos'][0]:g}, {d['pos'][2]:g})</dd></div></dl></section>'''
nav = ''.join(f'<a href="#{n}">{d["name"]}</a>' for n, d in info.items())
num = N.get('html', '')
open('gallery.html', 'w', encoding='utf8').write(f'''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Dusk Coast townsfolk, Pack 43</title>
<style>
@font-face{{font-family:Bitter;src:url(stage/assets/ui/hud38/Bitter.ttf);font-weight:100 900}}
:root{{--ink:#fff2d5;--gold:#edc083;--mute:#d0bfad;--bg:#1d1822;--panel:#282029;--line:#916640}}
*{{box-sizing:border-box}}html{{scroll-behavior:smooth}}body{{margin:0;background:var(--bg);color:var(--ink);font:400 17px/1.55 Bitter,Georgia,serif}}
.top{{position:relative}}.top img{{display:block;width:100%;max-height:78vh;object-fit:cover;object-position:50% 45%}}
.top div{{position:absolute;left:0;right:0;bottom:0;padding:90px max(24px,calc(50vw - 620px)) 26px;background:linear-gradient(transparent,var(--bg))}}
h1{{font-size:clamp(34px,5vw,60px);line-height:1.05;margin:0;font-weight:780;text-wrap:balance}}.top p{{margin:10px 0 0;color:var(--mute);max-width:60ch}}
nav{{position:sticky;top:0;z-index:2;background:var(--bg);border-bottom:1px solid var(--line);display:flex;gap:6px 22px;flex-wrap:wrap;padding:12px max(24px,calc(50vw - 620px))}}nav a{{color:var(--gold);text-decoration:none}}nav a:hover,nav a:focus-visible{{text-decoration:underline}}
main{{max-width:1288px;margin:auto;padding:8px 24px 80px}}section{{padding:52px 0 0;scroll-margin-top:40px}}
header{{display:flex;align-items:baseline;gap:18px;flex-wrap:wrap}}h2{{font-size:34px;margin:0;font-weight:760}}.job{{margin:0;color:var(--gold)}}.job span{{color:var(--mute);margin-left:14px}}
.about{{max-width:70ch;margin:8px 0 18px}}figure{{margin:0}}figcaption{{color:var(--mute);font-size:14px;padding-top:6px}}img{{max-width:100%}}
.views{{display:grid;grid-template-columns:1fr 1fr;gap:16px}}.views img,.clips img{{display:block;width:100%;border-radius:6px}}.clips{{display:grid;grid-template-columns:repeat(4,1fr);gap:16px;margin-top:16px}}
dl{{display:flex;flex-wrap:wrap;gap:8px 34px;margin:16px 0 0}}dt{{color:var(--mute);font-size:14px}}dd{{margin:0}}
.scroll{{overflow-x:auto}}table{{border-collapse:collapse;min-width:640px;width:100%;font-variant-numeric:tabular-nums}}th,td{{text-align:left;padding:9px 14px 9px 0;border-bottom:1px solid #4a3a35}}th{{color:var(--mute);font-weight:500}}h3{{margin:28px 0 8px;font-size:21px}}
@media(max-width:760px){{.views{{grid-template-columns:1fr}}.clips{{grid-template-columns:1fr 1fr}}}}
</style>
<div class="top"><img src="media/landing.jpg" alt="Haru's Landing with its townsfolk at dusk"><div><h1>The people of Dusk Coast</h1><p>Seven townsfolk for Region 1, standing in the 42b map. Every picture and clip below is the game's own renderer.</p></div></div>
<nav>{nav}<a href="#numbers">Numbers</a></nav><main>{cards}<section id="numbers"><h2>Numbers</h2>{N.get('verdict', '')}{num}</section></main></html>''')
print('gallery', len(cards))
