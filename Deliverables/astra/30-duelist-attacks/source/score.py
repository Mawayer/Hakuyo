from pathlib import Path
import numpy as np, csv, json, hashlib, zipfile, re
root=Path(__file__).resolve().parents[1]
p=root/'preview';qa=root/'qa'
a=np.fromfile(qa/'baseline.bin','<f4').reshape(-1,117,3)
b=np.fromfile(p/'roundtrip.bin','<f4').reshape(-1,117,3)
delta=np.abs(b-np.fromfile(p/'poses.bin','<f4').reshape(b.shape)).max()
assert np.isfinite(b).all() and delta<.0001
print('Max round-trip component delta',delta)
plan=json.loads((p/'plan.json').read_text())
orig=json.loads((qa/'baseline.json').read_text())
assert [x[1:] for x in plan]==[x[1:] for x in orig]
with (qa/'motion.csv').open('w',newline='') as g:
 w=csv.writer(g)
 w.writerow(['clip','duration_frames60','samples','main_hips_y_mm','new_hips_y_mm','main_hips_z_mm','new_hips_z_mm','main_wrist_max_height_difference_mm','new_wrist_max_height_difference_mm'])
 for _,n,(count,t) in plan:
  old=a[:count];new=b[:count]
  row=[n,round(t*60,2),count]
  for axis in [1,2]:
   row.extend([round(np.ptp(x[:,20,axis])*1000,1) for x in (old,new)])
  row.extend([round(np.max(np.abs(x[:,0,1]-x[:,7,1]))*1000,1) for x in (old,new)])
  w.writerow(row);print(*row)
  a=a[count:];b=b[count:]
assert len(a)==len(b)==0
assert (p/'duelist.res').read_bytes()==(root/'clips/duelist.res').read_bytes()
assert (p/'duelist.cfg').read_bytes()==(root/'clips/moves_patch.cfg').read_bytes()
assert "Failures 0" in (qa/'final-verify.txt').read_text(encoding='utf-8-sig')
if (qa/'clearance.csv').exists():
 m=np.loadtxt(qa/'clearance.csv',delimiter=',',usecols=range(2,7),skiprows=1)
 print('Checks',m.shape, m.min(axis=0),np.sum(m<.01,axis=0))
 assert len(m)==sum(x[2][0] for x in plan)
 if np.min(m)<.01:print('Inspect contact in clearance.csv')
for file in re.findall(r'src="([^"]+)"',(root/'gallery/index.html').read_text(encoding='utf-8')):
 assert (root/'gallery'/file).is_file(),file
if (root/'NOTES.md').exists() and (qa/'clearance.csv').exists():
 files=[root/'NOTES.md',root/'clips/moves_patch.cfg',root/'clips/duelist.res',qa/'final-verify.txt',qa/'clearance.csv',qa/'motion.csv']+[root/'gallery'/f'{n}.gif' for n in ['Combo','Passing','Spiral','Flurry']]
 with zipfile.ZipFile(root/'Duelist-30.zip','w',zipfile.ZIP_DEFLATED) as z:
  for f in files:z.write(f,f.relative_to(root).as_posix())
  z.writestr('SHA256SUMS.txt','\n'.join(hashlib.sha256(f.read_bytes()).hexdigest()+'  '+f.relative_to(root).as_posix() for f in files))
 with zipfile.ZipFile(root/'Duelist-30.zip') as z:
  assert z.testzip() is None
  assert all(z.read(f.relative_to(root).as_posix())==f.read_bytes() for f in files)
 print("ZIP matches",len(files),"files")
