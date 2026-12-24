import fs from 'fs';
import * as std from './std.mjs';
import * as W from './widgets.mjs';
import * as v7 from './v7_hannah.mjs';
import * as ein from './einfuehrung.mjs';
import * as neu from './neues.mjs';
import { IDS, NAMES } from './themes.mjs';
import { PICKS, einzeln, vergleich, spielmodus } from './icons3.mjs';
const out = '/home/claude/design/project2';
fs.rmSync(out, { recursive: true, force: true }); fs.mkdirSync(out, { recursive: true });
const rows = [
  ['Neu dazu: schneller verschieben, zurückholen, Arbeitstage, Sperrbildschirm', [['neu-alles-auf-heute', neu.allesAufHeute('marine', 'light'), 'Überfälliges mit einem Tipp auf heute'], ['neu-verschieben', neu.verschieben('marine', 'light'), 'Lange drücken, dann Verschieben'], ['neu-sperrbildschirm', neu.sperrbildschirm(), 'Sperrbildschirm: Countdown und zwei Tasten'], ['neu-mitteilungen', neu.mitteilungen('marine', 'light'), 'Countdown: Aus, Mit Mitteilung oder Alle Termine'], ['neu-kontrollzentrum', neu.kontrollzentrum(), 'Kontrollzentrum: zwei Tasten'], ['neu-suche', neu.suche(), 'Suche auf dem iPhone'], ['neu-arbeitstage', neu.arbeitstage(), 'Arbeit: nur Arbeitstage zählen'], ['neu-arbeitstage-einstellen', neu.arbeitstageEinstellen('marine', 'light'), 'Einstellungen, Listen: Arbeitstage und Feiertage'], ['neu-fokus', neu.fokus(), 'Ein iPhone-Fokus schaltet um'], ['neu-geloescht', neu.geloescht('marine', 'light'), 'Zuletzt gelöscht, 30 Tage lang']]],
  ['Alles und Listen: verschieden, aber gleich hoch', [['wechsel', std.wechsel('marine', 'light'), 'Zum Ausprobieren: oben auf Alles und Listen tippen', { is_interactive: true }], ['ansicht-alles', std.zeit('marine', 'light'), 'Alles'], ['ansicht-listen', std.listen('marine', 'light'), 'Listen']]],
  ['Widgets, neu gestaltet', [['widgets-hell', W.listen('marine', 'light'), 'Anstehend und Überblick, hell'], ['widget-zeit', W.zeiten('marine', 'light'), 'Ablaufende Zeit und Countdown, hell'], ['widgets-dunkel', W.listen('marine', 'dark'), 'Anstehend und Überblick, dunkel'], ['widget-zeit-dunkel', W.zeiten('marine', 'dark'), 'Ablaufende Zeit und Countdown, dunkel'], ['widget-sperre', W.sperre(), 'Sperrbildschirm'], ['widget-farben', W.farben(), 'In allen vier Farbthemen']]],
  ['Vier Farbthemen, hell', IDS.map((k, i) => [i === 0 ? 'Main' : `farbe-${k}-hell`, std.zeit(k, 'light'), i === 0 ? `${NAMES[k]}, hell (Standard)` : `${NAMES[k]}, hell`])],
  ['Vier Farbthemen, dunkel', IDS.map((k, i) => [`farbe-${k}-dunkel`, std.listen(k, 'dark'), i === 0 ? `${NAMES[k]}, dunkel (Standard)` : `${NAMES[k]}, dunkel`])],
  ['Weitere Ansichten', [['alle-listen', std.alleListen('marine', 'light'), 'Alle Listen zusammen'], ['ohne-termin', std.ohneTermin('marine', 'light'), 'Viele Aufgaben ohne Termin'], ['eintrag', W.eintrag('marine', 'light'), 'Eintrag im Detail'], ['verbinden', W.verbinden('marine', 'light'), 'Einmal verbinden, danach von selbst'], ['kalender', std.kalender('marine', 'light'), 'Kalender: Monat, darunter die weiteren Tage'], ['kalender-liste', std.kalenderListe('marine', 'light'), 'Kalender: Liste, nur Termine'], ['statistik', std.statistik('marine', 'light'), 'Statistik'], ['statistik-dunkel', std.statistik('marine', 'dark'), 'Statistik, dunkel']]],
  ['Einstellungen: jedes Thema nur einmal', [['einstellungen-start', std.einstellungenStart('marine', 'light'), 'Hauptseite'], ['ausblenden', std.ausblenden('marine', 'light'), 'Listen: bearbeiten, ein- und ausblenden'], ['einstellungen-kalender', std.einstellungenKalender('marine', 'light'), 'Kalender und Erinnerungen'], ['einstellungen', std.einstellungen('marine', 'light'), 'Einstellungen, Darstellung']]],
  ['App-Symbol: drei zur Wahl', [['symbol-vergleich', vergleich(), 'Drei zur Wahl'], ...PICKS.map(([k, n], i) => [`symbol-${i + 1}-${k}`, einzeln(i), n]), ['symbol-spielmodus', spielmodus(), 'Schlange']]],
  ['Privat und Arbeit: gleicher Aufbau, andere Farben', [['privat-zeit', std.bereich(0), 'Privat'], ['arbeit-zeit', std.bereich(1), 'Arbeit']]],
  ['Hannahconda Beta', [['hannahconda-schlange', v7.schlange('light'), 'Schlange, hell'], ['hannahconda-belohnung', v7.belohnung('light'), 'Belohnungen, ohne Regeln'], ['hannahconda-dunkel', v7.schlange('dark'), 'Schlange, dunkel'], ['hannahconda-freischalten', v7.freischalten('light'), 'Beim Freischalten, einmalig'], ['hannahconda-marine', v7.schlange('lightM'), 'Schlange in Marine, hell'], ['hannahconda-marine-dunkel', v7.schlange('darkM'), 'Schlange in Marine, dunkel'], ['hannahconda-farbwahl', v7.farbwahl('lightM'), 'Farbwahl: Pink oder Marine'], ['hannahconda-regeln', v7.regeln('light'), 'Punkteregeln, jetzt unter „Mehr“']]],
  ['Einführung für neue Nutzer, „Neu in 1.1“ nach dem Update', [...[0, 1, 2, 3].map((i) => [`einfuehrung-${i + 1}`, ein.seite(i), `Seite ${i + 1}`]), ['einfuehrung-start', ein.start(), 'Start'], ['einfuehrung-dunkel', ein.seite(0, 'dark'), 'Seite 1, dunkel'], ['neu-in-11', W.neuigkeiten('marine', 'light'), 'Nach dem Update: einmal „Neu in 1.1“'], ['neu-in-11-dunkel', W.neuigkeiten('marine', 'dark'), 'Neu in 1.1, dunkel']]]
];
const css = `@font-face{font-family:Inter;src:url(file:///home/claude/design/fonts/node_modules/@fontsource-variable/inter/files/inter-latin-wght-normal.woff2);font-weight:100 900}
@font-face{font-family:'Geist Mono';src:url(file:///home/claude/design/fonts/node_modules/@fontsource-variable/geist-mono/files/geist-mono-latin-wght-normal.woff2);font-weight:100 900}
@font-face{font-family:Nunito;src:url(file:///home/claude/design/fonts/node_modules/@fontsource-variable/nunito/files/nunito-latin-wght-normal.woff2);font-weight:200 1000}`;
const idx = { v: 3, createdOnFiles: { v: 1, at: '2026-12-22T09:53:48Z' }, title: 'Taskpilot 1.1 - neue Widgets, vier Farbthemen', launch: { view: 'canvas' }, pages: [], boards: {}, order: [], notes: {}, designSystems: [] };
rows.forEach(([name, list], r) => {
  const y = r * 1200;
  list.forEach(([n, h, title, mehr], i) => {
    fs.writeFileSync(`${out}/${n}.dc.html`, h);
    fs.writeFileSync(`/home/claude/design/shots/${n}.html`, h.replace(/<link[^>]+>/, '').replace(/<script src[^>]+><\/script>/, '').replace('<style>', `<style>${css}`));
    idx.boards[`${n}.dc.html`] = { x: i * 470, y, w: 390, h: 844, title, ...mehr }; idx.order.push(`${n}.dc.html`);
  });
  idx.notes[`row${r + 1}`] = { x: 0, y: y - 250, text: name, kind: 'title1', maxW: Math.max(1, list.length) * 470 - 80 };
});
fs.writeFileSync(`${out}/canvas.json`, JSON.stringify(idx, null, 1));
console.log(idx.order.length, 'Tafeln');
