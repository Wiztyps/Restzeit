"""Schreibt Restzeit.xcodeproj/project.pbxproj neu: gleiche Struktur wie XcodeGen, vorhandene Kennungen bleiben erhalten."""
import hashlib, os, re, sys
R = '/home/claude/restzeit/'
P = R + 'Restzeit.xcodeproj/project.pbxproj'
old = open('/home/claude/restzeit-v10/Restzeit.xcodeproj/project.pbxproj').read()

def section(name): return re.search(r'/\* Begin %s section \*/\n(.*?)/\* End %s section \*/' % (name, name), old, re.S).group(1)
def uid(key): return hashlib.md5(('restzeit:' + key).encode()).hexdigest()[:24].upper()

# --- vorhandene Kennungen nach Pfad -------------------------------------------------------------------------
refs = {m[1]: (m[2], m[3]) for m in re.finditer(r'\t\t(\w{24}) /\* (.*?) \*/ = \{isa = PBXFileReference; (.*?)\};\n', section('PBXFileReference'))}
groups = {}
for m in re.finditer(r'\t\t(\w{24})(?: /\* .*? \*/)? = \{\n\t\t\tisa = PBXGroup;\n\t\t\tchildren = \(\n(.*?)\t\t\t\);\n(.*?)\t\t\};\n', section('PBXGroup'), re.S):
    path = re.search(r'\t\t\tpath = (.*?);', m[3]); groups[m[1]] = (re.findall(r'\t\t\t\t(\w{24})', m[2]), path[1].strip('"') if path else '')
known_file, known_group = {}, {}
def walk(gid, base):
    for c in groups[gid][0]:
        if c in groups:
            p = os.path.join(base, groups[c][1]) if groups[c][1] else base
            if groups[c][1]: known_group[p] = c
            walk(c, p)
        elif c in refs:
            path = re.search(r'path = (.*?);', refs[c][1])[1].strip('"'); tree = re.search(r'sourceTree = (.*?);', refs[c][1])[1]
            if tree == '"<group>"': known_file[os.path.join(base, path)] = c
MAIN = re.search(r'mainGroup = (\w{24})', old)[1]; walk(MAIN, '')
known_build = {}
for sec, suffix in (('PBXSourcesBuildPhase', 'Sources'), ('PBXResourcesBuildPhase', 'Resources')):
    for m in re.finditer(r'\t\t(\w{24}) /\* \w+ \*/ = \{(.*?)\n\t\t\};', section(sec), re.S):
        for b in re.findall(r'\t\t\t\t(\w{24}) /\*', m[2]):
            f = re.search(r'%s /\* .*? \*/ = \{isa = PBXBuildFile; fileRef = (\w{24})' % b, old)[1]; known_build[(m[1], f)] = b

# --- Ziele -------------------------------------------------------------------------------------------------------
APP, WID, SHA = 'A0F80084DC08FA0EBC7D15A9', '73EF9B270C7AE146ECC514DA', uid('target:RestzeitShare')
T = {
    APP: dict(name='Restzeit', src='E278751B3AED088EF9B78F0D', res='0F43C0E24DBCCAD3EC87806F', fw='D808D61979FE5ECC334E60C3', product='138F2301B2052133331E8A1C', prod_name='Restzeit.app', type='application', pkg='60FDD497BBB8437AE04B73A4', list='9FCF2106434AEB06AE8BC7C7', dirs=['App', 'Shared'], skip=[]),
    WID: dict(name='RestzeitWidgets', src='0267F3A6A347000F8516DDA1', res='C5F4B7A467E4FD4E804FFF64', fw='774452CE2F554D92FBC15D93', product='DB64429899321F6C6B9EFB85', prod_name='RestzeitWidgets.appex', type='app-extension', pkg='81A2ACA94897548A4091D574', list='E395A67CDF04E838F921608C', dirs=['Widgets', 'Shared'], skip=[]),
    SHA: dict(name='RestzeitShare', src=uid('share:sources'), res=uid('share:resources'), fw=uid('share:frameworks'), product=uid('share:product'), prod_name='RestzeitShare.appex', type='app-extension', pkg=uid('share:package'), list=uid('share:configs'), dirs=['Share', 'Shared'], skip=['Shared/Intents'])
}
TYPES = {'.swift': ('sourcecode.swift', 'src'), '.xcassets': ('folder.assetcatalog', 'res'), '.xcprivacy': (None, 'res'), '.xcstrings': ('text.json.xcstrings', 'res'), '.js': ('sourcecode.javascript', 'res'), '.wav': ('audio.wav', 'res'),
         '.plist': ('text.plist', None), '.entitlements': ('text.plist.entitlements', None), '.xcconfig': ('text.xcconfig', None)}
q = lambda s: s if re.fullmatch(r'[A-Za-z0-9_./]+', s) else '"%s"' % s

# Abgelöst durch Resources/Localizable.xcstrings. Xcode hat die alten Dateien beim Bauen auf dem Mac ergänzt; im Repo bleiben sie
# unverändert liegen, damit „Pull“ nicht an diesen lokalen Änderungen scheitert.
OBSOLETE = {'App/Localizable.xcstrings', 'Widgets/Localizable.xcstrings'}
files, tree = {}, {}
for top in ('App', 'Config', 'Share', 'Shared', 'Widgets'):
    for d, dirs, names in os.walk(R + top):
        rel = os.path.relpath(d, R)
        if '.xcassets' in rel: dirs[:] = []; continue
        dirs[:] = sorted(dirs); entries = [x for x in dirs if x.endswith('.xcassets')] + [x for x in names if f'{rel}/{x}' not in OBSOLETE]
        for n in entries:
            ext = os.path.splitext(n)[1]
            if n.startswith('.'): continue
            assert ext in TYPES, f'{rel}/{n}'
            files[f'{rel}/{n}'] = known_file.get(f'{rel}/{n}') or uid(f'file:{rel}/{n}')
        subs = [x for x in dirs if not x.endswith('.xcassets')]
        tree[rel] = (sorted(subs, key=str.lower), sorted((x for x in entries if not x.startswith('.')), key=str.lower))
        dirs[:] = subs
gid = lambda p: known_group.get(p) or uid('group:' + p)

build, phases = {}, {}
for t, c in T.items():
    for phase in ('src', 'res'): phases[(t, phase)] = []
    for path, ref in files.items():
        if path.split('/')[0] not in c['dirs'] or any(path.startswith(s + '/') for s in c['skip']): continue
        kind = TYPES[os.path.splitext(path)[1]][1]
        if not kind: continue
        b = known_build.get((c[kind], ref)) or uid(f'build:{c["name"]}:{path}')
        label = f'{os.path.basename(path)} in {"Sources" if kind == "src" else "Resources"}'
        build[b] = f'{{isa = PBXBuildFile; fileRef = {ref} /* {os.path.basename(path)} */; }}', label
        phases[(t, kind)].append((os.path.basename(path), b, label))

FRAMEWORKS = {'SwiftUI.framework': '3EFC04B7D214B67CB084FA89', 'WidgetKit.framework': '7ACC8EB2CACF6BAE3D6A2EE6'}
fwfiles = {APP: [('2A2B224D8B442774CB7DC86A', 'RestzeitCore')], WID: [('2C5BFCC6489DA6F93591947A', 'RestzeitCore'), ('E6F32FBA16FF41C627179D13', 'WidgetKit.framework'), ('5489CF3E58D9FEEA323C5561', 'SwiftUI.framework')], SHA: [(uid('share:core'), 'RestzeitCore')]}
for t, l in fwfiles.items():
    for b, n in l:
        build[b] = (f'{{isa = PBXBuildFile; productRef = {T[t]["pkg"]} /* RestzeitCore */; }}' if n == 'RestzeitCore' else f'{{isa = PBXBuildFile; fileRef = {FRAMEWORKS[n]} /* {n} */; }}'), f'{n} in Frameworks'
EMBED = [('C08AA0676D847F7382F9A686', WID), (uid('share:embed'), SHA)]
for b, t in EMBED:
    build[b] = f'{{isa = PBXBuildFile; fileRef = {T[t]["product"]} /* {T[t]["prod_name"]} */; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }}', f'{T[t]["prod_name"]} in Embed Foundation Extensions'

out = []
def sec(name, body): out.append(f'/* Begin {name} section */\n{body}/* End {name} section */\n')
sec('PBXBuildFile', ''.join(f'\t\t{b} /* {l} */ = {v};\n' for b, (v, l) in sorted(build.items())))
proxies = [('082AADED518BDE5A9C322B7A', '64B48574FD2EA04914B7A4C8', WID), (uid('share:proxy'), uid('share:dependency'), SHA)]
sec('PBXContainerItemProxy', ''.join(f'\t\t{p} /* PBXContainerItemProxy */ = {{\n\t\t\tisa = PBXContainerItemProxy;\n\t\t\tcontainerPortal = 91D8A7E2967FF6F428CA01DF /* Project object */;\n\t\t\tproxyType = 1;\n\t\t\tremoteGlobalIDString = {t};\n\t\t\tremoteInfo = {T[t]["name"]};\n\t\t}};\n' for p, _, t in sorted(proxies)))
sec('PBXCopyFilesBuildPhase', section('PBXCopyFilesBuildPhase').replace('\t\t\t);\n\t\t\tname', ''.join(f'\t\t\t\t{b} /* {build[b][1]} */,\n' for b, _ in EMBED[1:]) + '\t\t\t);\n\t\t\tname'))
fr = {}
for path, ref in files.items():
    n = os.path.basename(path); ft = TYPES[os.path.splitext(n)[1]][0]
    fr[ref] = f'\t\t{ref} /* {n} */ = {{isa = PBXFileReference; {"lastKnownFileType = " + ft + "; " if ft else ""}path = {q(n)}; sourceTree = "<group>"; }};\n'
for r in ('138F2301B2052133331E8A1C', 'DB64429899321F6C6B9EFB85', 'FCE3630F292E23011EA392CA', *FRAMEWORKS.values()): fr[r] = f'\t\t{r} /* {refs[r][0]} */ = {{isa = PBXFileReference; {refs[r][1]}}};\n'
fr[T[SHA]['product']] = f'\t\t{T[SHA]["product"]} /* RestzeitShare.appex */ = {{isa = PBXFileReference; includeInIndex = 0; lastKnownFileType = "wrapper.app-extension"; path = RestzeitShare.appex; sourceTree = BUILT_PRODUCTS_DIR; }};\n'
sec('PBXFileReference', ''.join(fr[k] for k in sorted(fr)))
def phase(isa, items): return ''.join(f'\t\t{i} /* {n} */ = {{\n\t\t\tisa = {isa};\n\t\t\tbuildActionMask = 2147483647;\n\t\t\tfiles = (\n' + ''.join(f'\t\t\t\t{b} /* {l} */,\n' for b, l in fs) + '\t\t\t);\n\t\t\trunOnlyForDeploymentPostprocessing = 0;\n\t\t};\n' for i, n, fs in sorted(items))
sec('PBXFrameworksBuildPhase', phase('PBXFrameworksBuildPhase', [(T[t]['fw'], 'Frameworks', [(b, build[b][1]) for b, _ in fwfiles[t]]) for t in T]))
gs = {}
def group(i, label, children, tail): gs[i] = f'\t\t{i}{label} = {{\n\t\t\tisa = PBXGroup;\n\t\t\tchildren = (\n' + ''.join(f'\t\t\t\t{c} /* {n} */,\n' for c, n in children) + f'\t\t\t);\n{tail}\t\t\tsourceTree = "<group>";\n\t\t}};\n'
for p, (subs, names) in tree.items():
    n = os.path.basename(p); group(gid(p), f' /* {n} */', [(gid(f'{p}/{s}'), s) for s in subs] + [(files[f'{p}/{x}'], x) for x in names], f'\t\t\tpath = {q(n)};\n')
group('60F11663D3D8F37A30C951C8', ' /* Frameworks */', [(FRAMEWORKS[k], k) for k in sorted(FRAMEWORKS)], '\t\t\tname = Frameworks;\n')
group('97A8FA56B3E8838EAC9D9BCC', ' /* Packages */', [('FCE3630F292E23011EA392CA', 'RestzeitCore')], '\t\t\tpath = Packages;\n')
group('9D82007ADBF9AA8112C69BB7', ' /* Products */', [(T[t]['product'], T[t]['prod_name']) for t in (APP, SHA, WID)], '\t\t\tname = Products;\n')
group(MAIN, '', [(gid('App'), 'App'), (gid('Config'), 'Config'), ('97A8FA56B3E8838EAC9D9BCC', 'Packages'), (gid('Share'), 'Share'), (gid('Shared'), 'Shared'), (gid('Widgets'), 'Widgets'), ('60F11663D3D8F37A30C951C8', 'Frameworks'), ('9D82007ADBF9AA8112C69BB7', 'Products')], '')
sec('PBXGroup', ''.join(gs[k] for k in sorted(gs)))
def native(t):
    c = T[t]; ph = [(c['src'], 'Sources'), (c['res'], 'Resources'), (c['fw'], 'Frameworks')] + ([('2E44D53C823368EE1FF3CE51', 'Embed Foundation Extensions')] if t == APP else [])
    deps = ''.join(f'\t\t\t\t{d} /* PBXTargetDependency */,\n' for _, d, _ in proxies) if t == APP else ''
    return f'\t\t{t} /* {c["name"]} */ = {{\n\t\t\tisa = PBXNativeTarget;\n\t\t\tbuildConfigurationList = {c["list"]} /* Build configuration list for PBXNativeTarget "{c["name"]}" */;\n\t\t\tbuildPhases = (\n' + ''.join(f'\t\t\t\t{i} /* {n} */,\n' for i, n in ph) + f'\t\t\t);\n\t\t\tbuildRules = (\n\t\t\t);\n\t\t\tdependencies = (\n{deps}\t\t\t);\n\t\t\tname = {c["name"]};\n\t\t\tpackageProductDependencies = (\n\t\t\t\t{c["pkg"]} /* RestzeitCore */,\n\t\t\t);\n\t\t\tproductName = {c["name"]};\n\t\t\tproductReference = {c["product"]} /* {c["prod_name"]} */;\n\t\t\tproductType = "com.apple.product-type.{c["type"]}";\n\t\t}};\n'
sec('PBXNativeTarget', ''.join(native(t) for t in sorted(T)))
proj = section('PBXProject')
attr = f'\t\t\t\t\t{SHA} = {{\n\t\t\t\t\t\tDevelopmentTeam = "";\n\t\t\t\t\t\tProvisioningStyle = Automatic;\n\t\t\t\t\t}};\n'
proj = proj.replace(f'\t\t\t\t\t{APP} = {{', attr + f'\t\t\t\t\t{APP} = {{', 1).replace('\t\t\t\tde,\n\t\t\t);', '\t\t\t\tde,\n\t\t\t\ten,\n\t\t\t);')
proj = proj.replace(f'\t\t\t\t{WID} /* RestzeitWidgets */,\n', f'\t\t\t\t{SHA} /* RestzeitShare */,\n\t\t\t\t{WID} /* RestzeitWidgets */,\n')
sec('PBXProject', proj)
for isa, k, n in (('PBXResourcesBuildPhase', 'res', 'Resources'), ('PBXSourcesBuildPhase', 'src', 'Sources')):
    sec(isa, phase(isa, [(T[t][k], n, [(b, l) for _, b, l in sorted(phases[(t, k)], key=lambda x: (x[0].lower(), x[1]))]) for t in T]))
sec('PBXTargetDependency', ''.join(f'\t\t{d} /* PBXTargetDependency */ = {{\n\t\t\tisa = PBXTargetDependency;\n\t\t\ttarget = {t} /* {T[t]["name"]} */;\n\t\t\ttargetProxy = {p} /* PBXContainerItemProxy */;\n\t\t}};\n' for p, d, t in sorted(proxies, key=lambda x: x[1])))
conf = section('XCBuildConfiguration').replace('\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;\n\t\t\t\tCODE_SIGN_ENTITLEMENTS = "$(RZ_APP', '\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;\n\t\t\t\tASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS = YES;\n\t\t\t\tCODE_SIGN_ENTITLEMENTS = "$(RZ_APP')
assert conf.count('INCLUDE_ALL_APPICON_ASSETS') == 2 and conf.count('SWIFT_EMIT_LOC_STRINGS = YES') == 2
# Sonst schreibt Xcode bei jedem Bauen gefundene Texte in die Kataloge, und der nächste Pull stößt auf lokale Änderungen.
conf = conf.replace('SWIFT_EMIT_LOC_STRINGS = YES', 'SWIFT_EMIT_LOC_STRINGS = NO')
for name in ('Debug', 'Release'):
    conf += f'''\t\t{uid('share:config:' + name)} /* {name} */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
				APPLICATION_EXTENSION_API_ONLY = YES;
				CODE_SIGN_ENTITLEMENTS = "$(RZ_SHARE_ENTITLEMENTS)";
				ENABLE_PREVIEWS = YES;
				GENERATE_INFOPLIST_FILE = NO;
				INFOPLIST_FILE = Share/Info.plist;
				LD_RUNPATH_SEARCH_PATHS = "$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks";
				PRODUCT_BUNDLE_IDENTIFIER = "$(RZ_SHARE_BUNDLE_ID)";
				PRODUCT_NAME = RestzeitShare;
				SDKROOT = iphoneos;
				SKIP_INSTALL = YES;
				TARGETED_DEVICE_FAMILY = 1;
			}};
			name = {name};
		}};
'''
blocks = re.findall(r'\t\t\w{24} /\* \w+ \*/ = \{\n.*?\n\t\t\};\n', conf, re.S); assert ''.join(blocks) == conf
sec('XCBuildConfiguration', ''.join(sorted(blocks)))
lists = section('XCConfigurationList') + f'''\t\t{T[SHA]['list']} /* Build configuration list for PBXNativeTarget "RestzeitShare" */ = {{
			isa = XCConfigurationList;
			buildConfigurations = (
				{uid('share:config:Debug')} /* Debug */,
				{uid('share:config:Release')} /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Debug;
		}};
'''
blocks = re.findall(r'\t\t\w{24} /\* .*? \*/ = \{\n.*?\n\t\t\};\n', lists, re.S); assert ''.join(blocks) == lists
sec('XCConfigurationList', ''.join(sorted(blocks)))
sec('XCLocalSwiftPackageReference', section('XCLocalSwiftPackageReference'))
pk = section('XCSwiftPackageProductDependency') + f'\t\t{T[SHA]["pkg"]} /* RestzeitCore */ = {{\n\t\t\tisa = XCSwiftPackageProductDependency;\n\t\t\tproductName = RestzeitCore;\n\t\t}};\n'
sec('XCSwiftPackageProductDependency', ''.join(sorted(re.findall(r'\t\t\w{24} /\* .*? \*/ = \{\n.*?\n\t\t\};\n', pk, re.S))))
head = old[:old.index('/* Begin PBXBuildFile section */')]; tail = old[old.index('/* End XCSwiftPackageProductDependency section */') + len('/* End XCSwiftPackageProductDependency section */\n'):]
text = head + '\n'.join(out) + tail
open(sys.argv[1] if len(sys.argv) > 1 else P, 'w').write(text)
print(len(files), 'Dateien,', len(build), 'Einträge')
