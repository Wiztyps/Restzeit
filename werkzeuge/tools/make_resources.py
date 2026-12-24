import json, plistlib, re
R = '/home/claude/restzeit/'
def color(path, light, dark):
    def c(h): return {'color-space': 'srgb', 'components': {'red': '0x' + h[1:3], 'green': '0x' + h[3:5], 'blue': '0x' + h[5:7], 'alpha': '1.000'}}
    data = {'colors': [{'color': c(light), 'idiom': 'universal'}, {'appearances': [{'appearance': 'luminosity', 'value': 'dark'}], 'color': c(dark), 'idiom': 'universal'}], 'info': {'author': 'xcode', 'version': 1}}
    import os; os.makedirs(R + path, exist_ok=True)
    open(R + path + '/Contents.json', 'w').write(json.dumps(data, indent=2) + '\n')
color('App/Assets.xcassets/AccentColor.colorset', '#1C4172', '#94BBF3')
color('Widgets/Assets.xcassets/AccentColor.colorset', '#1C4172', '#94BBF3')
color('Widgets/Assets.xcassets/WidgetBackground.colorset', '#FFFFFF', '#171B22')
color('App/Assets.xcassets/LaunchBackground.colorset', '#ECF1F9', '#090C12')

def catalog(path, entries, manual=True):
    strings = {}
    for de, en in entries:
        strings[de] = {'extractionState': 'manual', 'localizations': {
            'de': {'stringUnit': {'state': 'translated', 'value': de}}, 'en': {'stringUnit': {'state': 'translated', 'value': en}}}}
    open(R + path, 'w').write(json.dumps({'sourceLanguage': 'de', 'strings': dict(sorted(strings.items())), 'version': '1.0'}, indent=2, ensure_ascii=False, separators=(',', ' : ')) + '\n')
def keyed(path, entries):
    strings = {k: {'extractionState': 'manual', 'localizations': {'de': {'stringUnit': {'state': 'translated', 'value': de}}, 'en': {'stringUnit': {'state': 'translated', 'value': en}}}} for k, de, en in entries}
    open(R + path, 'w').write(json.dumps({'sourceLanguage': 'de', 'strings': dict(sorted(strings.items())), 'version': '1.0'}, indent=2, ensure_ascii=False, separators=(',', ' : ')) + '\n')

shared = [
    ('Countdown', 'Countdown'),
    ('Wähle einen Eintrag. Ohne Auswahl erscheint der angeheftete bzw. nächste.', 'Choose an entry. Without a choice, the pinned or next one appears.'),
    ('Eintrag', 'Entry'), ('Anstehend', 'Coming up'), ('Zeigt die nächsten Einträge - optional gefiltert.', 'Shows the next entries, optionally filtered.'),
    ('Liste', 'List'), ('Art', 'Type'), ('Ablaufende Zeit', 'Running out'),
    ('Ein Strich je Tag, der noch bleibt. Ohne Auswahl erscheint der angeheftete bzw. nächste Eintrag.', 'One mark for each day left. Without a choice, the pinned or next entry appears.'),
    ('Eintrag erledigen', 'Complete entry'), ('Markiert eine Aufgabe als erledigt.', 'Marks a task as done.'), ('Eintrag-ID', 'Entry ID'),
    ('Alle', 'All'), ('Nur Aufgaben', 'Tasks only'), ('Nur Ereignisse', 'Events only'),
    ('Schreibfeld öffnen', 'Open entry field'), ('Eingabe', 'Input'), ('Tippen', 'Type'), ('Einsprechen', 'Dictate')
]
app = [
    ('Neuer Eintrag', 'New entry'),
    ('Notiert eine Aufgabe oder ein Ereignis. Datum, Uhrzeit, Ort und Wiederholung erkennt die App aus dem Text, zum Beispiel „Zahnarzt am 5. Januar um 10 Uhr“.', 'Notes a task or an event. The app recognizes date, time, place and repetition from the text, for example “dentist on January 5 at 10 am”.'),
    ('Text', 'Text'), ('Was soll ich notieren?', 'What should I note?'), ('${text} notieren', 'Note ${text}'),
    ('Eintrag einsprechen', 'Dictate an entry'), ('Öffnet die App und hört sofort zu.', 'Opens the app and starts listening right away.'),
    ('Was steht an?', "What's coming up?"), ('Nennt die nächsten offenen Aufgaben und Ereignisse und wie viel Zeit noch bleibt.', 'Tells you the next open tasks and events and how much time is left.'),
    ('Aufgabe erledigen', 'Complete task'), ('Markiert eine Aufgabe als erledigt. Wiederkehrende Aufgaben erhalten ihren nächsten Termin.', 'Marks a task as done. Repeating tasks get their next date.'),
    ('Aufgabe', 'Task'), ('${item} erledigen', 'Complete ${item}'), ('Eintrag öffnen', 'Open entry'),
    ('Privat oder Arbeit', 'Personal or work'), ('Bereich', 'Space'), ('Privat', 'Personal'), ('Arbeit', 'Work'), ('Nur Privat', 'Personal only'), ('Nur Arbeit', 'Work only'),
    ('Zeigt während dieses Fokus nur einen der beiden Bereiche. In der App muss dafür unter Listen „Privat und Arbeit trennen“ eingeschaltet sein.', 'Shows only one of the two spaces during this Focus. For this, “Separate personal and work” must be turned on in the app under Lists.')
]
widgets = [
    ('Ein Eintrag und die Tage, die noch bleiben. Aufgaben kannst du direkt abhaken.', 'One entry and the days left. You can check off tasks right in the widget.'),
    ('Die nächsten Einträge als Liste, auf Wunsch nur eine Liste, nur Aufgaben oder nur Ereignisse.', 'The next entries as a list, optionally limited to one list, tasks or events.'),
    ('Ein Strich je Tag: Vergangenes verblasst, die Stunden zählen live herunter.', 'One mark per day: the past fades while the hours count down live.'),
    ('Überblick', 'Overview'), ('Überfällig, heute und die nächsten sieben Tage in Zahlen.', 'Overdue, today and the next seven days in numbers.'),
    ('Neuer Eintrag', 'New entry'), ('Öffnet das Schreibfeld.', 'Opens the entry field.'), ('Öffnet das Schreibfeld und hört sofort zu.', 'Opens the entry field and starts listening right away.')
]
import os
for d in ('App/Resources', 'Widgets/Resources'): os.makedirs(R + d, exist_ok=True)
catalog('App/Resources/Localizable.xcstrings', shared + app)
catalog('Widgets/Resources/Localizable.xcstrings', shared + widgets)

# Alle Texte, die iOS selbst anzeigt, müssen in den Katalogen stehen.
def literals(files):
    found = set()
    for f in files:
        s = open(R + f).read()
        for pat in (r'LocalizedStringResource = "((?:[^"\\]|\\.)*)"', r'IntentDescription\(\s*"((?:[^"\\]|\\.)*)"', r'title: "((?:[^"\\]|\\.)*)"', r'requestValueDialog: "((?:[^"\\]|\\.)*)"',
                    r'shortTitle: "((?:[^"\\]|\\.)*)"', r'TypeDisplayRepresentation = "((?:[^"\\]|\\.)*)"', r'^\s*\.\w+: "((?:[^"\\]|\\.)*)"', r'configurationDisplayName\("((?:[^"\\]|\\.)*)"', r'\.description\("((?:[^"\\]|\\.)*)"', r'\.displayName\("((?:[^"\\]|\\.)*)"', r'\bLabel\("((?:[^"\\]|\\.)*)", systemImage', r'Summary\("((?:[^"\\]|\\.)*)"'):
            for m in re.findall(pat, s, re.M):
                m = re.sub(r'\\\(\\\.\$(\w+)\)', r'${\1}', m)
                if '\\(' not in m: found.add(m)
    return found
import glob, os
def rel(p): return [os.path.relpath(x, R) for x in glob.glob(R + p)]
for name, files, have in (('App', rel('App/Intents/*.swift') + rel('Shared/Intents/*.swift'), shared + app), ('Widgets', rel('Widgets/*.swift') + rel('Shared/Intents/*.swift'), shared + widgets)):
    need, got = literals(files), {d for d, _ in have}
    print(name, 'fehlt:', sorted(need - got), 'überflüssig:', sorted(got - need))

phrases = {
    'Neuer Eintrag in ${applicationName}': (['Neuer Eintrag in ${applicationName}', 'Neue Aufgabe in ${applicationName}', 'Erinnere mich mit ${applicationName}', 'Notiere in ${applicationName}'],
        ['New entry in ${applicationName}', 'New task in ${applicationName}', 'Remind me with ${applicationName}', 'Take a note in ${applicationName}']),
    'Eintrag einsprechen in ${applicationName}': (['Eintrag einsprechen in ${applicationName}'], ['Dictate an entry in ${applicationName}']),
    'Was steht an in ${applicationName}': (['Was steht an in ${applicationName}', 'Zeige meine Termine in ${applicationName}', '${applicationName} Übersicht'],
        ["What's coming up in ${applicationName}", 'Show my entries in ${applicationName}', '${applicationName} overview']),
    'Erledige ${item} in ${applicationName}': (['Erledige ${item} in ${applicationName}', '${applicationName} ${item} erledigt'], ['Complete ${item} in ${applicationName}', '${applicationName} ${item} is done']),
    'Öffne ${item} in ${applicationName}': (['Öffne ${item} in ${applicationName}'], ['Open ${item} in ${applicationName}'])
}
code = open(R + 'App/Intents/AppShortcuts.swift').read()
code_phrases = [re.sub(r'\\\(\\\.\$(\w+)\)', r'${\1}', p).replace('\\(.applicationName)', '${applicationName}') for block in re.findall(r'phrases: \[(.*?)\]', code, re.S) for p in re.findall(r'"((?:[^"\\]|\\.)*)"', block)]
assert code_phrases == [p for de, _ in phrases.values() for p in de], code_phrases
strings = {k: {'extractionState': 'extracted_with_value', 'localizations': {'de': {'stringSet': {'state': 'translated', 'values': de}}, 'en': {'stringSet': {'state': 'translated', 'values': en}}}} for k, (de, en) in phrases.items()}
open(R + 'App/AppShortcuts.xcstrings', 'w').write(json.dumps({'sourceLanguage': 'de', 'strings': dict(sorted(strings.items())), 'version': '1.0'}, indent=2, ensure_ascii=False, separators=(',', ' : ')) + '\n')

permissions = [
    ('NSCalendarsFullAccessUsageDescription', 'Deine Kalendertermine erscheinen in der App mit der Zeit, die noch bleibt. Umgekehrt trägt sie deine Ereignisse in einen eigenen Kalender ein und hält Änderungen auf beiden Seiten gleich. Was verbunden ist, bestimmst du in den Einstellungen.',
     'Your calendar events appear in the app with the time left. In return, it adds your events to a calendar of its own and keeps changes in sync on both sides. You decide what is connected in Settings.'),
    ('NSRemindersFullAccessUsageDescription', 'Deine Erinnerungen erscheinen in der App als Aufgaben. Umgekehrt trägt sie deine Aufgaben in eine eigene Erinnerungsliste ein. Abgehakt ist auf beiden Seiten abgehakt. Was verbunden ist, bestimmst du in den Einstellungen.',
     'Your reminders appear in the app as tasks. In return, it adds your tasks to a reminders list of its own. Checking something off counts on both sides. You decide what is connected in Settings.'),
    ('NSMicrophoneUsageDescription', 'Mit dem Mikrofon kannst du neue Einträge einsprechen, zum Beispiel „Zahnarzt am 5. Januar um 10 Uhr“. Aufnahmen werden nicht gespeichert.',
     'The microphone lets you dictate new entries, for example “dentist on January 5 at 10 am”. Recordings are not saved.'),
    ('NSSpeechRecognitionUsageDescription', 'Die App wandelt Gesprochenes in Text um und macht daraus einen Eintrag. Das geschieht direkt auf deinem iPhone, ohne Internet.',
     'The app turns what you say into text and creates an entry from it. This happens right on your iPhone, without the internet.')
]
keyed('App/InfoPlist.xcstrings', permissions)

p = R + 'App/Info.plist'; d = plistlib.load(open(p, 'rb'))
for k, de, _ in permissions: d[k] = de
d['CFBundleDisplayName'] = '$(RZ_APP_NAME)'
w = plistlib.load(open(R + 'Widgets/Info.plist', 'rb')); w['CFBundleDisplayName'] = '$(RZ_APP_NAME)'; plistlib.dump(w, open(R + 'Widgets/Info.plist', 'wb'), sort_keys=False)
d['UILaunchScreen'] = {'UIColorName': 'LaunchBackground'}
d['UIFileSharingEnabled'] = True
d['NSSupportsLiveActivities'] = True
d['LSSupportsOpeningDocumentsInPlace'] = True
order = list(d)
i = order.index('NSRemindersFullAccessUsageDescription') + 1
for k in ('NSMicrophoneUsageDescription', 'NSSpeechRecognitionUsageDescription'): order.remove(k); order.insert(i, k); i += 1
order.remove('UIFileSharingEnabled'); order.insert(order.index('LSSupportsOpeningDocumentsInPlace') + 1, 'UIFileSharingEnabled')
plistlib.dump({k: d[k] for k in order}, open(p, 'wb'), sort_keys=False)

plistlib.dump({
    'CFBundleDevelopmentRegion': '$(DEVELOPMENT_LANGUAGE)', 'CFBundleDisplayName': '$(RZ_APP_NAME)', 'CFBundleExecutable': '$(EXECUTABLE_NAME)', 'CFBundleIdentifier': '$(PRODUCT_BUNDLE_IDENTIFIER)',
    'CFBundleInfoDictionaryVersion': '6.0', 'CFBundleName': '$(PRODUCT_NAME)', 'CFBundlePackageType': '$(PRODUCT_BUNDLE_PACKAGE_TYPE)', 'CFBundleShortVersionString': '$(MARKETING_VERSION)', 'CFBundleVersion': '$(CURRENT_PROJECT_VERSION)',
    'NSExtension': {
        'NSExtensionAttributes': {
            'NSExtensionActivationRule': {
                'NSExtensionActivationSupportsText': True, 'NSExtensionActivationSupportsWebURLWithMaxCount': 1, 'NSExtensionActivationSupportsWebPageWithMaxCount': 1,
                'NSExtensionActivationSupportsImageWithMaxCount': 5, 'NSExtensionActivationSupportsFileWithMaxCount': 5
            },
            'NSExtensionJavaScriptPreprocessingFile': 'SharePage'
        },
        'NSExtensionPointIdentifier': 'com.apple.share-services', 'NSExtensionPrincipalClass': '$(PRODUCT_MODULE_NAME).ShareViewController'
    },
    'RZAppGroupIdentifier': '$(RZ_APP_GROUP_ID)'
}, open(R + 'Share/Info.plist', 'wb'), sort_keys=False)
import shutil
shutil.copy(R + 'Widgets/Entitlements/RestzeitWidgets-AppGroup.entitlements', R + 'Share/Entitlements/RestzeitShare-AppGroup.entitlements')
shutil.copy(R + 'Widgets/PrivacyInfo.xcprivacy', R + 'Share/PrivacyInfo.xcprivacy')
print('ok')
