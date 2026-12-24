"""Contact sheet: python sheet.py out.jpg cols cell_w file..."""
import sys
from PIL import Image, ImageDraw
out, cols, w = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
ims=[]
for f in sys.argv[4:]:
    i=Image.open(f).convert("RGB"); i=i.resize((w,int(i.height*w/i.width)),Image.LANCZOS)
    ImageDraw.Draw(i).text((6,4),f.replace("\\","/").split("/")[-1],fill=(255,255,0)); ims.append(i)
h=max(i.height for i in ims); rows=-(-len(ims)//cols)
s=Image.new("RGB",(cols*w,rows*h))
for k,i in enumerate(ims): s.paste(i,(k%cols*w,k//cols*h))
s.save(out,quality=88)
