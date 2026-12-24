import sys
from playwright.sync_api import sync_playwright
from PIL import Image
names = sys.argv[2:]; out = sys.argv[1]
S='/home/claude/design/shots/'
ims=[]
with sync_playwright() as p:
    b = p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--allow-file-access-from-files'])
    for n in names:
        pg = b.new_page(viewport={'width':390,'height':844}, device_scale_factor=1.25)
        pg.goto('file://'+S+n+'.html'); pg.evaluate('document.fonts.ready'); pg.wait_for_timeout(200)
        f=S+n+'.png'; pg.screenshot(path=f); pg.close(); ims.append(Image.open(f).convert('RGB'))
    b.close()
W=sum(i.width for i in ims)+20*(len(ims)-1); H=max(i.height for i in ims)
c=Image.new('RGB',(W,H),(120,124,130)); x=0
for i in ims: c.paste(i,(x,0)); x+=i.width+20
c.save(S+out)
