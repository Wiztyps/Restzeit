import sys
from playwright.sync_api import sync_playwright
from PIL import Image
names, out, cols = sys.argv[1].split(','), sys.argv[2], int(sys.argv[3])
args = ['--no-sandbox', '--allow-file-access-from-files', '--disable-background-networking', '--disable-component-update', '--disable-sync', '--no-first-run', '--disable-default-apps']
ims = []
with sync_playwright() as p:
    b = p.chromium.launch(executable_path='/usr/bin/google-chrome', args=args)
    pg = b.new_page(viewport={'width': 390, 'height': 844}, device_scale_factor=1.25)
    for n in names:
        pg.goto(f'file:///home/claude/design/shots/{n}.html'); pg.wait_for_timeout(200); pg.screenshot(path='/tmp/_s.png'); ims.append(Image.open('/tmp/_s.png').convert('RGB').copy())
    b.close()
w, h = ims[0].size; rows = (len(ims) + cols - 1) // cols
W = Image.new('RGB', (cols * (w + 16), rows * (h + 16)), (150, 150, 150))
for i, im in enumerate(ims): W.paste(im, ((i % cols) * (w + 16), (i // cols) * (h + 16)))
W.save(out)
