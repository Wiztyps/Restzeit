#!/usr/bin/env python3
"""Typprüfung des App-Codes gegen nachgebildete Apple-Schnittstellen.
Aufruf: check.py <repo> [app|widgets|share ...] [--stubs]"""
import os, re, subprocess, sys, shutil, hashlib, pathlib
repo = pathlib.Path(sys.argv[1]).resolve()
targets = [a for a in sys.argv[2:] if not a.startswith('--')] or ['app', 'widgets', 'share']
STUBS = pathlib.Path('/home/claude/stubs')
OUT = pathlib.Path('/tmp/stubmods'); OUT.mkdir(exist_ok=True)
ENV = '. /opt/swift6/env.sh && '
# Reihenfolge nach Abhängigkeiten
MODS = [('FoundationShims', ['FoundationShims.swift']), ('CoreGraphics', ['CoreGraphics.swift']), ('UniformTypeIdentifiers', ['UniformTypeIdentifiers.swift']), ('Combine', ['Combine.swift']),
        ('UIKit', ['UIKit.swift']), ('SwiftUI', ['SwiftUI.swift', 'SwiftUI2.swift']), ('SwiftData', ['SwiftData.swift']), ('AppIntents', ['AppIntents.swift']), ('ActivityKit', ['ActivityKit.swift']), ('CoreSpotlight', ['CoreSpotlight.swift']), ('WidgetKit', ['WidgetKit.swift']),
        ('EventKit', ['EventKit.swift']), ('EventKitUI', ['EventKitUI.swift']), ('UserNotifications', ['UserNotifications.swift']), ('BackgroundTasks', ['BackgroundTasks.swift']), ('CloudKit', ['CloudKit.swift']),
        ('CoreData', ['CoreData.swift']), ('Charts', ['Charts.swift']), ('AVFoundation', ['AVFoundation.swift']), ('Speech', ['Speech.swift']), ('Vision', ['Vision.swift']), ('PDFKit', ['PDFKit.swift']), ('ImageIO', ['ImageIO.swift']), ('Contacts', ['Contacts.swift'])]
def sh(cmd, cwd=None):
    p = subprocess.run(['bash', '-c', ENV + cmd], capture_output=True, text=True, cwd=cwd or str(OUT))
    return p.returncode, p.stdout + p.stderr
def build(name, files, extra=''):
    src = [str(f) for f in files]
    h = hashlib.sha1((extra + ''.join(open(f).read() for f in src) + build.chain).encode()).hexdigest()
    build.chain = h
    stamp = OUT / f'{name}.stamp'
    if stamp.exists() and stamp.read_text() == h and (OUT / f'{name}.swiftmodule').exists(): return True
    code, out = sh(f'swiftc -emit-module -swift-version 5 -module-name {name} -parse-as-library -I {OUT} -o {OUT}/{name}.swiftmodule {extra} -suppress-warnings ' + ' '.join(src))
    if code != 0:
        print(f'STUB {name} FEHLER'); print('\n'.join(l for l in out.splitlines() if 'error' in l)[:6000]); return False
    stamp.write_text(h); return True
build.chain = ''
for name, files in MODS:
    extra = '' if name == 'FoundationShims' else '-module-alias __x=__x' if False else ''
    if name != 'FoundationShims': extra = '-Xfrontend -import-module -Xfrontend FoundationShims'
    if not build(name, [STUBS / f for f in files], extra): sys.exit(2)
if '--stubs' in sys.argv: print('Stubs ok'); sys.exit(0)
core = sorted((repo / 'Packages/RestzeitCore/Sources/RestzeitCore').glob('*.swift'))
chain = build.chain
if not build('RestzeitCore', core): sys.exit(2)
MODELATTR = re.compile(r'@Attribute\([^)]*\)|@Attribute|@Relationship\([^)]*\)|@Relationship|@Transient')
def prep(path, text):
    # @Model -> gewöhnliche beobachtbare Klasse
    text = MODELATTR.sub('', text)
    text = re.sub(r'@Model\s+(public\s+)?(final\s+)?class\s+(\w+)', r'final class \3: PersistentModel', text)
    text = text.replace('@main', '')
    text = re.sub(r'\b\w+ as CFData\b', 'CFData()', text); text = re.sub(r'\b\w+ as CFDictionary\b', 'CFDictionary()', text)
    text = re.sub(r'@Query\s+(private\s+)?var\s+(\w+):\s*\[(\w+)\]', r'@Query(FetchDescriptor<\3>()) \1var \2: [\3]', text)
    return text
SETS = {'app': ['App', 'Shared'], 'widgets': ['Widgets', 'Shared'], 'share': ['Share', 'Shared']}
SKIP = {'share': ['Shared/Intents']}
rc = 0
for t in targets:
    if not (repo / SETS[t][0]).exists(): print(f'== {t}: Ordner fehlt'); continue
    work = pathlib.Path(f'/tmp/checksrc/{t}'); shutil.rmtree(work, ignore_errors=True); work.mkdir(parents=True)
    files = []
    for d in SETS[t]:
        for f in sorted((repo / d).rglob('*.swift')):
            rel = f.relative_to(repo)
            if any(str(rel).startswith(x) for x in SKIP.get(t, [])): continue
            dst = work / str(rel).replace('/', '__')
            dst.write_text(prep(rel, f.read_text())); files.append(str(dst))
    lst = work / 'files.txt'; lst.write_text('\n'.join(files))
    defs = '-D DEBUG' if '--debug' in sys.argv else ''
    code, out = sh(f'swiftc {'-emit-sil -Onone -o /dev/null' if '--sil' in sys.argv else '-typecheck'} -wmo -swift-version 5 -parse-as-library -module-name Restzeit{t} -I {OUT} -Xfrontend -import-module -Xfrontend FoundationShims {defs} -Xfrontend -warn-long-expression-type-checking=1500 @{lst}')
    seen, errs, warns = set(), [], []
    for l in out.splitlines():
        m = re.match(r'(/tmp/checksrc/\S+?):(\d+):(\d+): (error|warning): (.*)', l)
        if m and l not in seen:
            seen.add(l)
            e = f"{pathlib.Path(m[1]).name.replace('__','/')}:{m[2]}: {m[5]}"
            (errs if m[4] == 'error' else warns).append(e)
    if code != 0 and not errs: print(out[-6000:])
    print(f'== {t}: {len(errs)} Fehler, {len(warns)} Warnungen')
    lim = 400 if '--all' in sys.argv else 60
    for e in errs[:lim]: print('  F', e)
    if '--warn' in sys.argv:
        for w in warns[:lim]: print('  W', w)
    rc |= bool(errs)
sys.exit(rc)
