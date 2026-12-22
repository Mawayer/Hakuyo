"""Applies pack 35 to a copy of the game: apply_to_copy.py <project folder>. Used for this pack's in-game check."""
import re,subprocess,sys
from pathlib import Path
H=Path(__file__).resolve().parent;T=H.parent;P=Path(sys.argv[1]).resolve()
def text(p):
 raw=p.read_bytes().decode('utf8');return raw.replace('\r\n','\n'),'\r\n' in raw
def write(p,s,crlf):p.write_bytes((s.replace('\n','\r\n') if crlf else s).encode('utf8'))
def sections(s):return {m[1]:m[0].rstrip('\n')+'\n' for m in re.finditer(r'^\[([^\]]+)\]\n.*?(?=^\[[^\]\n]+\]\n|\Z)',s,re.S|re.M)}
for cfg in ['duelist','guardian']:
 p=P/('config/hero_moves/%s.cfg'%cfg);s,c=text(p)
 for name,body in sections((T/('clips/%s_patch.cfg'%cfg)).read_text()).items():
  # a section ends with its feet list; comments that introduce the next section stay
  m=re.search(r'^\[%s\]\n.*?^\]\n(?:feet=\[.*?^\]\n)?'%re.escape(name),s,re.S|re.M)
  s=s[:m.start()]+body+s[m.end():] if m else s.rstrip('\n')+'\n\n'+body
  print('replaced' if m else 'added',cfg,name)
 write(p,s,c)
for f in ['pose_baker_roll.patch','hero_dash.patch','class_check_dash.patch']:
 q=H/f;target=P/re.search(r'^\+\+\+ b/(\S+)',q.read_text(encoding='utf8'),re.M)[1];s,c=text(target);write(target,s,False)
 subprocess.run(['patch','--no-backup-if-mismatch',str(target),str(q)],check=True);s,_=text(target);write(target,s,c)
