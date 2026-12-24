import sys
from PIL import Image
for p in sys.argv[1:]:
    im=Image.open(p).convert('RGB')
    w,h=im.size
    # Ecken: weicht ein kleiner Bereich vom Nachbarn ab?
    out=[]
    for name,(x0,y0) in {'ol':(0,0),'or':(w-12,0),'ul':(0,h-12),'ur':(w-12,h-12)}.items():
        c=im.crop((x0,y0,x0+12,y0+12))
        px=c.load()
        rows=[''.join('#' if sum(px[x,y])<120 else '.' for x in range(12)) for y in range(6)]
        out.append((name,rows, [px[x,0] for x in range(0,6)]))
    print(p.split('/')[-1])
    for o in out: print('  ',o[0],o[1][:5],o[2])
