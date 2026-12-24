"""Schreibt die drei Webseiten (Start, Support, Datenschutz) auf Deutsch und Englisch nach restzeit-site.

Der Name der App steht nur in NAME. Die Adressen im Netz bleiben, wie sie sind."""
import base64, re

OUT = '/home/claude/restzeit-site/'
STAND_DE, STAND_EN = '23. Dezember 2026', 'December 23, 2026'
MAIL = 'developekayu@outlook.com'
NAME = 'Taskpilot'
STORE = 'https://apps.apple.com/de/app/id6848832170'
icon = open('/tmp/icons/AppIcon__light.svg').read().replace('\n', '')
favicon = 'data:image/svg+xml;base64,' + base64.b64encode(icon.replace('<rect width="1024" height="1024" fill="url(#xb)"/>', '<rect width="1024" height="1024" rx="229" fill="url(#xb)"/>').encode()).decode()
inline = re.sub(r' width="1024" height="1024" viewBox', ' viewBox', icon, count=1).replace('<svg ', '<svg class="icon" role="img" aria-label="App-Symbol" ', 1)

CSS = """:root{--bg:#fff;--fg:#151c26;--muted:#58606a;--brand:#1c4172;--button:#1c4172;--card:#ecf1f9;--line:#d7dce4}
@media (prefers-color-scheme:dark){:root{--bg:#090c12;--fg:#eef0f4;--muted:#a3aab3;--brand:#94bbf3;--button:#2f4c74;--card:#171b22;--line:#2d333b}}
*{box-sizing:border-box}
html{-webkit-text-size-adjust:100%;scroll-padding-top:1rem}
body{margin:0;background:var(--bg);color:var(--fg);font:17px/1.6 -apple-system,BlinkMacSystemFont,"Segoe UI",system-ui,sans-serif}
a{color:var(--brand)}
.wrap{max-width:42rem;margin:0 auto;padding:0 1.25rem}
header{border-bottom:1px solid var(--line)}
header .wrap{display:flex;flex-wrap:wrap;align-items:center;justify-content:space-between;gap:.3rem 1rem;padding-top:.9rem;padding-bottom:.9rem}
.brand{font-weight:700;font-size:1.15rem;color:var(--brand);text-decoration:none}
nav a{margin-left:1rem;text-decoration:none}
nav a:first-child{margin-left:0}
nav a[aria-current]{font-weight:600;text-decoration:underline}
main{padding:2rem 0 3rem}
section+section{margin-top:3.5rem;border-top:1px solid var(--line);padding-top:2.5rem}
h1{font-size:1.9rem;line-height:1.2;margin:0 0 .5rem}
h2{font-size:1.25rem;margin:2.2rem 0 .5rem}
h3{font-size:1.05rem;margin:1.5rem 0 .25rem}
p,ul{margin:.5rem 0}
ul{padding-left:1.25rem}
li{margin:.35rem 0}
.lead{font-size:1.15rem;color:var(--muted);margin:.5rem 0 1.25rem}
.meta{color:var(--muted);font-size:.95rem}
.switch{font-size:.95rem;margin:0 0 1.5rem}
.icon{display:block;width:6.5rem;height:6.5rem;border-radius:22.4%;margin:0 0 1.25rem}
.card{background:var(--card);border-radius:.9rem;padding:.6rem 1.15rem;margin:1.25rem 0}
.button{display:inline-block;background:var(--button);color:#fff;text-decoration:none;font-weight:600;padding:.75rem 1.1rem;border-radius:.7rem;margin:.75rem .5rem .25rem 0;overflow-wrap:anywhere}
footer{border-top:1px solid var(--line);color:var(--muted);font-size:.9rem}
footer .wrap{padding-top:1rem;padding-bottom:2rem}
footer a{color:var(--muted)}"""


def page(file, title, description, de, en):
    def nav(name, text): return f'<a href="{name}"' + (' aria-current="page"' if name == file else '') + f'>{text}</a>'
    html = f"""<!DOCTYPE html>
<html lang="de">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="light dark">
<title>{title}</title>
<meta name="description" content="{description}">
<link rel="icon" href="{favicon}">
<style>
{CSS}
</style>
</head>
<body>
<header><div class="wrap">
<a class="brand" href="index.html">{NAME}</a>
<nav>{nav('support.html', 'Support')}{nav('datenschutz.html', 'Datenschutz')}<a href="#en" lang="en">English</a></nav>
</div></header>

<main><div class="wrap">
<section id="de">
{de.strip()}
</section>

<section id="en" lang="en">
{en.strip()}
</section>
</div></main>

<footer><div class="wrap">{NAME} · Yukon Hochkirch Acosta · <a href="support.html">Support</a> · <a href="datenschutz.html">Datenschutz · Privacy</a></div></footer>
</body>
</html>
"""
    open(OUT + file, 'w').write(html)


page('index.html', f'{NAME} - Countdowns, Fristen und Aufgaben für das iPhone',
     f'{NAME} zeigt, wie viel Zeit bleibt: für Aufgaben, Fristen und Termine, automatisch verbunden mit Kalender und Erinnerungen, mit Widgets. Ohne Konto, Werbung und Tracking.',
     f"""
{inline}
<h1>{NAME}</h1>
<p class="lead">Wie viel Zeit bleibt noch? {NAME} zeigt es dir, für Aufgaben, Fristen und Termine.</p>
<ul>
<li>Was nicht rechtzeitig erledigt ist, bleibt als überfällig stehen</li>
<li>Einmalig, in festem Rhythmus oder ab dem Tag der Erledigung neu gestartet</li>
<li>Einmal verbunden, laufen Kalender und Erinnerungen in beide Richtungen von selbst mit</li>
<li>Eintippen, einsprechen oder aus anderen Apps teilen, Datum und Ort erkennt die App</li>
<li>Widgets für Home- und Sperrbildschirm, Countdown kurz vor dem Termin, Mitteilungen, Siri und Kurzbefehle</li>
<li>Kein Konto, keine Werbung, kein Tracking. Synchronisierung über deine private iCloud</li>
</ul>
<p><a class="button" href="{STORE}">Im App Store ansehen</a></p>
<p><a href="support.html">Support und Kontakt</a> · <a href="datenschutz.html">Datenschutzerklärung</a></p>
<p class="meta">Für das iPhone mit iOS 18 oder neuer, auf Deutsch und Englisch. Bis Version 1.0 hieß die App „Restzeit“.</p>
""", f"""
<h1>{NAME}</h1>
<p class="lead">How much time is left? {NAME} shows you, for tasks, deadlines and events.</p>
<ul>
<li>Whatever isn't finished in time stays overdue until it is</li>
<li>Once, in a fixed rhythm or restarting on the day you complete it</li>
<li>Once connected, Calendar and Reminders stay in sync both ways by themselves</li>
<li>Type, dictate or share from other apps, and the app recognizes date and place</li>
<li>Widgets for the Home Screen and Lock Screen, a countdown shortly before an event, notifications, Siri and Shortcuts</li>
<li>No account, no ads, no tracking. Sync through your private iCloud</li>
</ul>
<p><a class="button" href="{STORE}">View in the App Store</a></p>
<p><a href="support.html#en">Support and contact</a> · <a href="datenschutz.html#en">Privacy policy</a></p>
<p class="meta">For iPhone with iOS 18 or later, in English and German. Up to version 1.0 the app was called “Restzeit”.</p>
""")

page('support.html', f'Support - {NAME}', f'Hilfe und Kontakt zur iPhone-App {NAME}. Help and contact for the iPhone app {NAME}.',
     f"""
<h1>Support für {NAME}</h1>
<p class="lead">Fragen, Probleme oder Ideen? Schreib mir, ich helfe gern.</p>
<p><a class="button" href="mailto:{MAIL}?subject={NAME}%20Support">{MAIL}</a></p>
<p class="meta">Nenne bitte die App-Version (<em>Einstellungen → Hilfe und Info</em>) und die iOS-Version deines iPhones. {NAME} läuft auf dem iPhone mit iOS 18 oder neuer.</p>

<h2>Häufige Fragen</h2>

<h3>Wie verbinde ich Kalender und Erinnerungen?</h3>
<p>Tippe unter <em>Einstellungen → Kalender und Erinnerungen</em> auf „Automatisch verbinden“ und erlaube den Zugriff. Danach läuft alles von selbst: Deine Aufgaben stehen auch in Erinnerungen und deine Ereignisse im Kalender, jeweils unter „{NAME}“. Neue Termine und Erinnerungen von dort erscheinen in der App. Abgehakt ist auf beiden Seiten abgehakt. Kalender kennen kein Abhaken, deshalb steht dort ein „✓“ vor dem Titel, außer bei Terminen mit Teilnehmern.</p>
<p>Was du nur nicht sehen willst, blendest du unter <em>Einstellungen → Listen</em> aus. Ganz abschalten lässt sich ein Kalender oder eine Liste unter <em>Einzelne Kalender trennen</em>. In Kalender und Erinnerungen bleibt dabei alles, wie es ist.</p>

<h3>Meine Aufgaben fehlen im Apple Kalender.</h3>
<p>Aufgaben stehen in Erinnerungen, und der Apple Kalender zeigt sie mit an, wenn sie einen Termin haben. Tippe dort unten auf <em>Kalender</em> und schalte <em>Geplante Erinnerungen</em> ein.</p>

<h3>Ein neuer Termin erscheint nicht sofort.</h3>
<p>{NAME} aktualisiert sich beim Öffnen, bei Änderungen und regelmäßig, solange die App offen ist. Im Hintergrund bestimmt iOS den Zeitpunkt. Ziehe die Übersicht nach unten, um sofort abzugleichen.</p>

<h3>Mein Google- oder Outlook-Kalender fehlt.</h3>
<p>Füge den Account auf dem iPhone hinzu: <em>Einstellungen → Apps → Kalender → Kalenderaccounts → Account hinzufügen</em>. Danach erscheint er in {NAME}.</p>

<h3>Wie teile ich etwas an {NAME}?</h3>
<p>Tippe in Safari, Mail, Fotos oder einer anderen App auf „Teilen“ und wähle {NAME}. Fehlt das Symbol, scrolle in der App-Reihe nach rechts zu „Mehr“ und schalte {NAME} dort ein.</p>

<h3>Mitteilungen kommen nicht an.</h3>
<p>Prüfe unter <em>Einstellungen → Mitteilungen</em>, ob sie erlaubt sind, und ob beim Eintrag eine Mitteilung gesetzt ist. Bei Einträgen aus Kalender und Erinnerungen melden sich diese Apps selbst, so wie es dort eingestellt ist. Soll auch Taskpilot daran erinnern, schalte es an derselben Stelle ein. Auch ein Fokus von iOS kann Mitteilungen unterdrücken.</p>

<h3>Wie kommt der Countdown auf den Sperrbildschirm?</h3>
<p>Von selbst: für den nächsten Eintrag mit Uhrzeit und Mitteilung, ab iOS 26 zwei Stunden vorher. Mit älterem iOS beginnt er, wenn du {NAME} in den letzten vier Stunden vor dem Termin öffnest. Beim ersten Mal fragt iOS, ob du Live-Aktivitäten erlaubst. Fehlt er trotzdem, schalte sie in den iPhone-Einstellungen bei {NAME} ein. Unter <em>Einstellungen → Mitteilungen → Countdown</em> gilt er auf Wunsch für alle Termine, auch die aus verbundenen Kalendern, oder gar nicht.</p>

<h3>Das Widget zeigt nichts an.</h3>
<p>Öffne {NAME} einmal und warte kurz. Hilft das nicht, entferne das Widget und füge es neu hinzu. Eine Anleitung steht unter <em>Einstellungen → Hilfe und Info → Widgets und Tasten einrichten</em>.</p>

<h3>Wie sichere ich meine Daten?</h3>
<p>Schalte unter <em>Einstellungen → Daten und Sicherung</em> „Automatisch sichern“ ein. Am sichersten ist ein eigener Ordner in iCloud Drive, denn der Ordner der App verschwindet, wenn du sie löschst.</p>

<h3>Ich habe etwas aus Versehen gelöscht.</h3>
<p>Unter <em>Einstellungen → Daten und Sicherung → Zuletzt gelöscht</em> holst du es 30 Tage lang zurück.</p>

<h3>Auf meinem neuen iPhone sind keine Einträge.</h3>
<p>Melde dich mit derselben Apple-ID an, schalte iCloud ein und installiere {NAME}. Die Einträge erscheinen nach kurzer Zeit, das iPhone braucht dafür Internet. Hilft das nicht, kannst du unter <em>Daten und Sicherung</em> eine Sicherungsdatei wiederherstellen.</p>

<h3>Geht {NAME} mit Siri?</h3>
<p>Ja, zum Beispiel mit „Neuer Eintrag in {NAME}“ oder „Was steht an in {NAME}?“. Alle Kurzbefehle findest du in der Kurzbefehle-App unter {NAME}.</p>

<h3>Wie lösche ich alle meine Daten?</h3>
<p><em>Einstellungen → Daten und Sicherung → Alle Daten löschen.</em> Mit iCloud gilt das auch für deine anderen Geräte. Kalender und Erinnerungen bleiben unverändert, auch die Kopien unter „{NAME}“. Den Kalender und die Liste löschst du bei Bedarf in den Apps von Apple.</p>
""", f"""
<h1>Support for {NAME}</h1>
<p class="lead">Questions, problems or ideas? Write to me, I'm happy to help.</p>
<p><a class="button" href="mailto:{MAIL}?subject={NAME}%20Support">{MAIL}</a></p>
<p class="meta">Please include the app version (<em>Settings → Help and info</em>) and the iOS version of your iPhone. {NAME} runs on iPhone with iOS 18 or later.</p>

<h2>Frequently asked questions</h2>

<h3>How do I connect Calendar and Reminders?</h3>
<p>Under <em>Settings → Calendar and Reminders</em>, turn on “Connect automatically” and allow access. From then on, everything happens by itself: your tasks also appear in Reminders and your events in Calendar, both under “{NAME}”. New events and reminders from there appear in the app. Done is done on both sides. Calendars have no checkmark, so a “✓” appears in front of the title, except for events with invitees.</p>
<p>If you just don't want to see something, hide it under <em>Settings → Lists</em>. To turn a calendar or list off completely, use <em>Disconnect single calendars</em>. Everything stays as it is in Calendar and Reminders.</p>

<h3>My tasks are missing in Apple's Calendar.</h3>
<p>Tasks are kept in Reminders, and Apple's Calendar shows them if they have a date. Tap <em>Calendars</em> at the bottom there and turn on <em>Scheduled Reminders</em>.</p>

<h3>A new event doesn't appear right away.</h3>
<p>{NAME} updates when you open it, on every change and regularly while it is open. In the background, iOS decides when. Pull down the overview to sync right away.</p>

<h3>My Google or Outlook calendar is missing.</h3>
<p>Add the account on your iPhone: <em>Settings → Apps → Calendar → Calendar Accounts → Add Account</em>. It then appears in {NAME}.</p>

<h3>How do I share something to {NAME}?</h3>
<p>Tap “Share” in Safari, Mail, Photos or another app and choose {NAME}. If the icon is missing, scroll the row of apps to the right, tap “More” and turn on {NAME}.</p>

<h3>Notifications don't arrive.</h3>
<p>Check under <em>Settings → Notifications</em> whether they are allowed, and whether the entry has a notification. For entries from Calendar and Reminders, those apps notify you themselves, the way it is set up there. If you want Taskpilot to notify you about them too, turn it on in the same place. A Focus in iOS can also silence notifications.</p>

<h3>How does the countdown get onto the Lock Screen?</h3>
<p>By itself: for the next entry with a time and a notification, two hours before on iOS 26 or later. On older versions it starts when you open {NAME} within four hours before the event. The first time, iOS asks whether you allow Live Activities. If it still doesn't appear, turn them on for {NAME} in iPhone Settings. Under <em>Settings → Notifications → Countdown</em>, you can have it run for all dates, including those from connected calendars, or turn it off.</p>

<h3>The widget is empty.</h3>
<p>Open {NAME} once and wait a moment. If that doesn't help, remove the widget and add it again. You'll find instructions under <em>Settings → Help and info → Set up widgets and controls</em>.</p>

<h3>How do I back up my data?</h3>
<p>Turn on “Back up automatically” under <em>Settings → Data and backup</em>. A folder of your own in iCloud Drive is the safest choice, because the app's folder disappears when you delete the app.</p>

<h3>I deleted something by mistake.</h3>
<p>You can restore it for 30 days under <em>Settings → Data and backup → Recently deleted</em>.</p>

<h3>My new iPhone shows no entries.</h3>
<p>Sign in with the same Apple Account, turn on iCloud and install {NAME}. The entries appear after a short while; the iPhone needs an internet connection. If that doesn't help, restore a backup file under <em>Data and backup</em>.</p>

<h3>Does {NAME} work with Siri?</h3>
<p>Yes, for example with “New entry in {NAME}” or “What's coming up in {NAME}?”. You'll find all shortcuts in the Shortcuts app under {NAME}.</p>

<h3>How do I delete all my data?</h3>
<p><em>Settings → Data and backup → Delete all data.</em> With iCloud, this also applies to your other devices. Calendar and Reminders stay as they are, including the copies under “{NAME}”. If you like, delete that calendar and list in Apple's apps.</p>
""")

page('datenschutz.html', f'Datenschutzerklärung - {NAME}',
     f'Datenschutzerklärung der iPhone-App {NAME}: keine Konten, keine Werbung, kein Tracking, keine eigenen Server. Privacy policy in English below.',
     f"""
<h1>Datenschutzerklärung</h1>
<p class="meta">für die App „{NAME}“ (bis Version 1.0 „Restzeit“) · Stand: {STAND_DE}</p>

<div class="card">
<p><strong>Kurz gesagt:</strong> {NAME} erhebt keine Daten über dich. Es gibt kein Konto, keine Werbung, keine Analyse- oder Tracking-Dienste und keinen eigenen Server. Alles, was du in der App einträgst, bleibt auf deinem Gerät und, wenn du iCloud nutzt, in deiner privaten iCloud. In Kalender und Erinnerungen schreibt die App nur, wenn du sie verbindest.</p>
</div>

<h2>Verantwortlicher</h2>
<p>Yukon Hochkirch Acosta<br>
E-Mail: <a href="mailto:{MAIL}">{MAIL}</a></p>

<h2>Daten auf deinem Gerät</h2>
<p>Die App speichert deine Einträge, Listen, den Verlauf erledigter Aufgaben und deine Einstellungen auf deinem Gerät. Damit Widgets und die Teilen-Funktion arbeiten können, liegt eine Kopie der offenen Einträge in einem gemeinsamen Speicherbereich der App (App Group). Auch dieser Bereich liegt nur auf deinem Gerät.</p>
<p>Gelöschte Einträge bleiben ab Version 1.1 noch 30 Tage lang unter „Zuletzt gelöscht“, damit du sie zurückholen kannst. Danach entfernt die App sie von selbst.</p>

<h2>iCloud-Synchronisierung</h2>
<p>Ist auf deinem iPhone ein iCloud-Account angemeldet, speichert {NAME} deine Inhalte zusätzlich in deiner <strong>privaten iCloud-Datenbank</strong> bei Apple und gleicht sie mit deinen anderen Geräten ab. Auf diese Daten habe ich keinen Zugriff. Ohne iCloud-Account bleiben alle Daten auf dem Gerät. Für die Verarbeitung durch Apple gilt die <a href="https://www.apple.com/de/legal/privacy/" rel="noopener">Datenschutzrichtlinie von Apple</a>.</p>

<h2>Kalender und Erinnerungen</h2>
<p>Auf deine Kalender und Erinnerungen greift die App nur zu, wenn du es erlaubst, und nur auf deinem Gerät. Ich bekomme keine Kalenderdaten.</p>
<ul>
<li><strong>Importieren:</strong> Die App liest Termine und Erinnerungen, damit du einzelne übernehmen kannst.</li>
<li><strong>Verbinden (ab Version 1.1):</strong> Tippst du auf „Verbinden“, hält die App beide Seiten gleich. Sie liest deine Termine und Erinnerungen und trägt neue, geänderte und abgehakte Einträge dort ein. Für deine eigenen Einträge legt sie einen Kalender und eine Erinnerungsliste mit dem Namen „{NAME}“ an. Löschst du einen eigenen Eintrag, verschwindet auch seine Kopie dort. In anderen Kalendern und Listen wird nur gelöscht, was du auf Nachfrage bestätigst. Bis du auf „Verbinden“ tippst, ist das ausgeschaltet. Du kannst es jederzeit ganz oder für einzelne Kalender und Listen beenden.</li>
<li><strong>Anzeigen:</strong> Termine aus verbundenen Kalendern und solchen, die du dafür auswählst, blendet die App in ihrem Kalender ein.</li>
</ul>
<p>Gehört ein verbundener Kalender zu einem Account bei einem anderen Anbieter, z. B. Google oder Outlook, überträgt iOS die Änderungen dorthin, genau wie bei der Kalender-App. Dafür gelten die Bestimmungen dieses Anbieters. „In Kalender eintragen“ öffnet den Dialog des Systems. Gespeichert wird dort nur, was du selbst bestätigst.</p>

<h2>Einsprechen (ab Version 1.1)</h2>
<p>Sprichst du einen Eintrag ein, nutzt die App Mikrofon und Spracherkennung, wenn du beides erlaubst. Die Erkennung läuft auf deinem iPhone und nicht im Internet. Aufnahmen werden nicht gespeichert.</p>

<h2>Teilen an {NAME} (ab Version 1.1)</h2>
<p>Teilst du einen Text, eine Webseite, ein Bild, eine Datei oder einen Kontakt an {NAME}, liest die App daraus Angaben wie Titel, Datum und Ort. Das geschieht auf deinem Gerät, auch bei Text in Bildern. Gespeichert wird nur der Eintrag, den du bestätigst, nicht die Datei selbst.</p>

<h2>Kalenderdateien und Abo-Adressen</h2>
<p>Öffnest du eine Kalenderdatei (.ics), liest die App sie nur auf deinem Gerät. Gibst du eine Abo-Adresse ein (z. B. die Privatadresse eines Google-Kalenders), ruft die App den Kalender direkt beim jeweiligen Anbieter ab. Dabei erhält dieser Anbieter, wie bei jedem Internetabruf, technisch notwendige Daten wie deine IP-Adresse. Die Adresse wird nur auf deinem Gerät gespeichert.</p>

<h2>Orte, Links und Kontakte</h2>
<p>Tippst du in einem Eintrag auf Ort, Link, Telefonnummer oder E-Mail-Adresse, öffnet iOS die passende App, z. B. Karten, Safari oder Telefon, und übergibt ihr diese Angabe. Von selbst passiert das nicht.</p>

<h2>Mitteilungen und Sperrbildschirm</h2>
<p>Mitteilungen werden auf deinem Gerät geplant und angezeigt. Es gibt keinen Mitteilungsdienst von mir.</p>
<p>Vor einem Termin kann die App ab Version 1.1 einen Countdown auf dem Sperrbildschirm zeigen, mit Titel, Uhrzeit und Ort. Er entsteht auf deinem Gerät. Unter <em>Einstellungen → Mitteilungen</em> schaltest du ihn ab.</p>

<h2>Datensicherung und Export</h2>
<p>Sicherungsdateien enthalten alle deine Einträge. Die automatische Sicherung legt sie im Ordner der App auf deinem iPhone ab (sichtbar in der App „Dateien“) oder in dem Ordner, den du wählst, z. B. in iCloud Drive. Exportierte Dateien (Sicherung, Tabelle, PDF) gehen nur dorthin, wohin du sie teilst.</p>

<h2>Siri und Kurzbefehle</h2>
<p>Nutzt du {NAME} mit Siri oder Kurzbefehlen, verarbeitet Apple deine Anfragen nach den eigenen Datenschutzbestimmungen. Damit Siri deine Einträge beim Namen findet, stellt die App ihre Titel dem System auf deinem Gerät bereit.</p>

<h2>Suche auf dem iPhone (ab Version 1.1)</h2>
<p>Damit du offene Einträge über die Suche von iOS findest, trägt die App Titel, Termin, Ort, Liste, Person und Notizen in den Suchindex deines iPhones ein. Er liegt auf deinem Gerät. Erledigte und gelöschte Einträge entfernt die App dort wieder. In den iOS-Einstellungen kannst du {NAME} von der Suche ausnehmen.</p>

<h2>Daten löschen</h2>
<ul>
<li>Einzelne Einträge stehen nach dem Löschen noch 30 Tage unter <em>Einstellungen → Daten und Sicherung → Zuletzt gelöscht</em>. Dort kannst du sie auch sofort endgültig löschen.</li>
<li>Alles auf einmal: <em>Einstellungen → Daten und Sicherung → Alle Daten löschen</em>. Mit iCloud wird die Löschung auf deine anderen Geräte übertragen. Kalender und Erinnerungen bleiben unverändert, auch die Kopien unter „{NAME}“.</li>
<li>Löschst du die App, werden die Daten auf dem Gerät entfernt, auch der Ordner der App mit ihren Sicherungen. Sicherungen in einem eigenen Ordner bleiben erhalten. Auch die Daten in deiner privaten iCloud bleiben bestehen, damit sie bei einer Neuinstallation zurückkommen. Du kannst sie in den iOS-Einstellungen unter <em>[dein Name] → iCloud → Speicher verwalten</em> löschen.</li>
</ul>

<h2>Diese Webseite</h2>
<p>Diese Seiten (Start, Support, Datenschutz) liegen bei GitHub Pages (GitHub, Inc., USA). Beim Aufruf protokolliert GitHub nach eigenen Angaben die IP-Adresse der Besucher aus Sicherheitsgründen, auch ohne GitHub-Konto. Dabei können Daten in die USA gelangen. Ich setze auf diesen Seiten keine Cookies, Zähler oder Skripte ein, binde nichts von fremden Servern ein und werte keine Zugriffe aus. Rechtsgrundlage ist das berechtigte Interesse an einer sicheren und stabilen Bereitstellung der Seiten (Art. 6 Abs. 1 lit. f DSGVO). Mehr dazu steht in der <a href="https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement" rel="noopener">Datenschutzerklärung von GitHub</a>.</p>

<h2>Deine Rechte</h2>
<p>Da ich über die App keine personenbezogenen Daten von dir verarbeite, liegen bei mir keine Daten vor, über die ich Auskunft geben oder die ich berichtigen oder löschen könnte. Bei Fragen schreib mir eine E-Mail. Du hast außerdem das Recht, dich bei einer Datenschutz-Aufsichtsbehörde zu beschweren.</p>

<h2>Änderungen</h2>
<p>Ändert sich der Umgang der App mit Daten, passe ich diese Erklärung an. Der aktuelle Stand steht oben.</p>
""", f"""
<h1>Privacy policy</h1>
<p class="meta">for the app “{NAME}” (up to version 1.0 “Restzeit”) · Last updated: {STAND_EN}</p>

<div class="card">
<p><strong>In short:</strong> {NAME} collects no data about you. There is no account, no advertising, no analytics or tracking and no server of its own. Everything you enter stays on your device and, if you use iCloud, in your private iCloud. The app only writes to Calendar and Reminders if you connect them.</p>
</div>

<h2>Controller</h2>
<p>Yukon Hochkirch Acosta<br>
Email: <a href="mailto:{MAIL}">{MAIL}</a></p>

<h2>Data on your device</h2>
<p>The app stores your entries, lists, the history of completed tasks and your settings on your device. So that widgets and the share feature can work, a copy of the open entries is kept in a storage area shared by the app's own parts (App Group). This area is also only on your device.</p>
<p>From version 1.1, deleted entries stay under “Recently deleted” for another 30 days so that you can restore them. After that, the app removes them by itself.</p>

<h2>iCloud sync</h2>
<p>If your iPhone is signed in to iCloud, {NAME} also stores your content in your <strong>private iCloud database</strong> at Apple and syncs it with your other devices. I have no access to this data. Without an iCloud account, all data stays on the device. Apple's processing is governed by <a href="https://www.apple.com/legal/privacy/" rel="noopener">Apple's privacy policy</a>.</p>

<h2>Calendar and Reminders</h2>
<p>The app only accesses your calendars and reminders if you allow it, and only on your device. I receive no calendar data.</p>
<ul>
<li><strong>Import:</strong> The app reads events and reminders so that you can add selected ones.</li>
<li><strong>Connect (from version 1.1):</strong> If you tap “Connect”, the app keeps both sides the same. It reads your events and reminders and adds new, changed and completed entries there. For your own entries it creates a calendar and a reminders list named “{NAME}”. If you delete an entry of your own, its copy there is deleted as well. In other calendars and lists, the app only deletes something after asking you. This is off until you tap “Connect”, and you can end it at any time, entirely or for individual calendars and lists.</li>
<li><strong>Show:</strong> The app displays events from connected calendars, and from those you choose for this, in its calendar.</li>
</ul>
<p>If a connected calendar belongs to an account with another provider, such as Google or Outlook, iOS transfers the changes there, just as it does for the Calendar app. That provider's terms apply. “Add to Calendar” opens the system dialog and only saves what you confirm.</p>

<h2>Dictation (from version 1.1)</h2>
<p>If you dictate an entry, the app uses the microphone and speech recognition, provided you allow both. Recognition runs on your iPhone, not on the internet. Recordings are not stored.</p>

<h2>Sharing to {NAME} (from version 1.1)</h2>
<p>If you share text, a web page, an image, a file or a contact to {NAME}, the app reads details such as title, date and place from it. This happens on your device, including for text in images. Only the entry you confirm is saved, not the file itself.</p>

<h2>Calendar files and subscription addresses</h2>
<p>If you open a calendar file (.ics), the app reads it only on your device. If you enter a subscription address (for example the private address of a Google calendar), the app fetches the calendar directly from that provider. As with any internet request, the provider receives technically necessary data such as your IP address. The address is stored only on your device.</p>

<h2>Places, links and contacts</h2>
<p>If you tap a place, link, phone number or email address in an entry, iOS opens the matching app, for example Maps, Safari or Phone, and passes that detail to it. This never happens on its own.</p>

<h2>Notifications and Lock Screen</h2>
<p>Notifications are scheduled and shown on your device. I do not run a notification service.</p>
<p>From version 1.1, the app can show a countdown on the Lock Screen before an event, with title, time and place. It is created on your device. You can turn it off under <em>Settings → Notifications</em>.</p>

<h2>Backup and export</h2>
<p>Backup files contain all your entries. The automatic backup saves them to the app's folder on your iPhone (visible in the Files app) or to the folder you choose, for example in iCloud Drive. Exported files (backup, table, PDF) only go where you share them.</p>

<h2>Siri and Shortcuts</h2>
<p>If you use {NAME} with Siri or Shortcuts, Apple processes your requests under its own privacy policy. So that Siri can find your entries by name, the app makes their titles available to the system on your device.</p>

<h2>Search on your iPhone (from version 1.1)</h2>
<p>So that you can find open entries with iOS search, the app adds title, date, place, list, person and notes to your iPhone's search index. It is stored on your device. The app removes completed and deleted entries from it. In iOS Settings you can exclude {NAME} from search.</p>

<h2>Deleting data</h2>
<ul>
<li>After you delete them, single entries stay under <em>Settings → Data and backup → Recently deleted</em> for 30 days. You can also delete them permanently there right away.</li>
<li>Everything at once: <em>Settings → Data and backup → Delete all data</em>. With iCloud, the deletion is carried over to your other devices. Calendar and Reminders stay as they are, including the copies under “{NAME}”.</li>
<li>If you delete the app, its data is removed from the device, including the app's folder with its backups. Backups in a folder of your own are kept. The data in your private iCloud also remains, so that it returns when you reinstall the app. You can delete it in iOS Settings under <em>[your name] → iCloud → Manage Storage</em>.</li>
</ul>

<h2>This website</h2>
<p>These pages (home, support, privacy) are hosted on GitHub Pages (GitHub, Inc., USA). According to GitHub, visitors' IP addresses are logged for security purposes, even without a GitHub account, and data may be transferred to the USA. I use no cookies, counters or scripts on these pages, embed nothing from third-party servers and do not evaluate visits. The legal basis is the legitimate interest in providing the pages securely and reliably (Art. 6(1)(f) GDPR). Details are in <a href="https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement" rel="noopener">GitHub's privacy statement</a>.</p>

<h2>Your rights</h2>
<p>Because I do not process any personal data about you through the app, I hold no data that I could disclose, correct or delete. If you have questions, send me an email. You also have the right to lodge a complaint with a data protection authority.</p>

<h2>Changes</h2>
<p>If the way the app handles data changes, I will update this policy. The date is shown at the top.</p>
""")
print('ok')
