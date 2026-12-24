import json, os, shutil, subprocess, sys
from PIL import Image
SRC, CAT = '/tmp/icons', '/home/claude/restzeit/App/Assets.xcassets'
names = json.load(open(f'{SRC}/list.json'))
for old in os.listdir(CAT):
    if old.endswith('.appiconset'): shutil.rmtree(f'{CAT}/{old}')
total = 0
for name in names:
    folder = f'{CAT}/{name}.appiconset'; os.makedirs(folder)
    images = []
    for mode, suffix in (('light', ''), ('dark', '-Dark'), ('tinted', '-Tinted')):
        png = f'{SRC}/{name}{suffix}.png'
        subprocess.run(['rsvg-convert', '-w', '1024', '-h', '1024', f'{SRC}/{name}__{mode}.svg', '-o', png], check=True)
        im = Image.open(png)
        if mode == 'light':
            assert im.convert('RGBA').getextrema()[3] == (255, 255), name  # App Store: ohne Transparenz
            im = im.convert('RGB')
        elif mode == 'tinted':
            im = im.convert('LA')
        else:
            im = im.convert('RGBA')
        file = f'{name}{suffix}.png'
        im.save(f'{folder}/{file}', compress_level=9); total += os.path.getsize(f'{folder}/{file}')
        entry = {'filename': file, 'idiom': 'universal', 'platform': 'ios', 'size': '1024x1024'}
        if mode != 'light': entry = {'appearances': [{'appearance': 'luminosity', 'value': mode}], **entry}
        images.append(entry)
    json.dump({'images': images, 'info': {'author': 'xcode', 'version': 1}}, open(f'{folder}/Contents.json', 'w'), indent=2)
print(len(names), 'Symbole,', round(total / 1e6, 1), 'MB')
# Schlange für die Anzeige in der App
folder = f'{CAT}/LogoSchlange.imageset'; os.makedirs(folder, exist_ok=True)
sys.path.insert(0, '/tmp')
# Dieselbe in Marine
folder = f'{CAT}/LogoSchlangeMarine.imageset'; os.makedirs(folder, exist_ok=True)
for mode, suffix in (('light', ''), ('dark', '-Dark')):
    png = f'{folder}/LogoSchlangeMarine{suffix}.png'
    subprocess.run(['rsvg-convert', '-w', '336', '-h', '336', f'{SRC}/LogoSchlangeMarine__{mode}.svg', '-o', png], check=True)
    Image.open(png).convert('RGB').save(png, compress_level=9)
json.dump({'images': [{'filename': 'LogoSchlangeMarine.png', 'idiom': 'universal'},
                      {'appearances': [{'appearance': 'luminosity', 'value': 'dark'}], 'filename': 'LogoSchlangeMarine-Dark.png', 'idiom': 'universal'}],
           'info': {'author': 'xcode', 'version': 1}}, open(f'{folder}/Contents.json', 'w'), indent=2)
# Reiter „Schlange“: 28 Punkte, als Schablone, damit iOS die Farbe bestimmt
folder = f'{CAT}/TabSchlange.imageset'; os.makedirs(folder, exist_ok=True)
images = []
for scale in (1, 2, 3):
    file = f'TabSchlange@{scale}x.png' if scale > 1 else 'TabSchlange.png'
    subprocess.run(['rsvg-convert', '-w', str(28 * scale), '-h', str(28 * scale), f'{SRC}/TabSchlange.svg', '-o', f'{folder}/{file}'], check=True)
    images.append({'filename': file, 'idiom': 'universal', 'scale': f'{scale}x'})
json.dump({'images': images, 'info': {'author': 'xcode', 'version': 1}, 'properties': {'template-rendering-intent': 'template'}},
          open(f'{folder}/Contents.json', 'w'), indent=2)
