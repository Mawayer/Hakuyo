from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import hashlib, re, csv, json
from PIL import Image
root=Path(__file__).resolve().parents[1]
paths=['gallery.html','NOTES.md','armory.png','.gdignore','qa/main.tsv','qa/cameras.csv','qa/metrics.csv','qa/report.log','qa/cameras.log','qa/studio.log','stage/cameras.gd','stage/studio.gd','stage/stress39.gd']
for group in ['models/*.glb','pairs/*.glb','sheets/*.png','views/*','source/*.py','source/*.cjs','source/*.json','qa/full_*.png','qa/crowd_*.log','qa/repeat_*.log']:
 paths.extend(p.relative_to(root).as_posix() for p in sorted(root.glob(group)))
for ref in re.findall(r'\]\(([^)]+)\)',(root/'NOTES.md').read_text(encoding='utf-8')):
 if not ref.startswith("https:") and not ref.endswith('/'): assert ref in paths,ref
for s in paths:
 if s.endswith('.png'):
  im=Image.open(root/s); im.verify()
for f in ['qa/report.log','qa/studio.log','qa/cameras.log','qa/crowd_lancer.log','qa/crowd_swordsman.log','qa/repeat_lancer.log','qa/repeat_swordsman.log']:
 text=(root/f).read_text(encoding='utf-8')
 assert 'ERROR:' not in text and 'WARNING:' not in text,f
assert len([s for s in paths if s.endswith('.glb')])==25
assert len([s for s in paths if s.startswith('sheets/')])==13
assert len([s for s in paths if s.startswith('views/')])==49
cam=list(csv.DictReader((root/'qa/cameras.csv').open()))
assert len(cam)==70 and all(r['visible']=='true' for r in cam)
for r in cam:
 if r['model'].startswith('k'):
  assert float(r['top_dot_up'])>.98 and float(r['normal_dot_out'])>0
report=(root/'qa/report.log').read_text(encoding='utf-8')
for m in (root/'models').glob('*.glb'):
 assert re.search(r'^'+m.stem+r' \| prop .* \| ok$',report,re.M)
def sha(b): return hashlib.sha256(b).hexdigest()
(root/'SHA256.txt').write_text(''.join(sha((root/p).read_bytes())+'  '+p+'\n' for p in sorted(paths)),encoding='utf-8')
paths.append('SHA256.txt')
archive=root/'Hakuyo-Pack-39.zip'
with ZipFile(archive,'w',compression=ZIP_DEFLATED,compresslevel=6) as z:
 for name in paths:z.write(root/name,'39-weapon-set/'+name)
with ZipFile(archive) as z:
 assert not z.testzip()
 for n in paths:assert z.read('39-weapon-set/'+n)==(root/n).read_bytes()
 print('Verified',len(z.namelist()),'files',archive.stat().st_size,'bytes',sha(archive.read_bytes()))

