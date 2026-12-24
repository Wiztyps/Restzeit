import sys
from playwright.sync_api import sync_playwright
src, out, w, h, scale = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), float(sys.argv[5]) if len(sys.argv) > 5 else 1.5
with sync_playwright() as p:
    b = p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox', '--allow-file-access-from-files', '--disable-background-networking', '--disable-component-update', '--disable-sync', '--no-first-run', '--disable-default-apps'])
    pg = b.new_page(viewport={'width': w, 'height': h}, device_scale_factor=scale)
    pg.goto('file://' + src); pg.wait_for_timeout(250); pg.screenshot(path=out); b.close()
