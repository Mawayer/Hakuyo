from pathlib import Path
import csv, numpy as np
import edges
from PIL import Image
q=Path('../qa')
buf=np.fromfile('trial-roundtrip.bin','f').reshape(-1,117,3)
b=np.fromfile('roundtrip.bin','f').reshape(buf.shape)
old=(q/'clearance.csv').read_text().splitlines()
out=old[:1]
off=0
for (_,k),samples in edges.poses.items():
 count=len(samples)
 if k in ('twin_cut1','twin_cut2','twin_cut3'):
  M=np.array([edges.clearance(t) for t in buf[off:off+count]])
  print(k,M.min(0),flush=True)
  for j,v in enumerate(M):out.append(','.join(old[off+1+j].split(',')[:2])+','+','.join('%.4f'%x for x in v))
 else:
  assert np.array_equal(buf[off:off+count],b[off:off+count])
  out.extend(old[off+1:off+count+1])
 off+=count
assert off==len(b)==494
(q/'refined-clearance.csv').write_text('\n'.join(out))
