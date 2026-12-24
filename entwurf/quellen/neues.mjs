// Sieben Ergänzungen für 1.1: schneller verschieben, Zuletzt gelöscht, Arbeitstage, Sperrbildschirm, Kontrollzentrum, Fokus, Suche
import { F, board } from './lib.mjs';
import { THEMES } from './themes.mjs';
import { extra } from './extra.mjs';
import { app } from './icons3.mjs';
import { LC, E, R, B, S, num, status, tabs, seg, row, card, sec, sum, gruppe, unter, klein, schalter, root, entry, datumKopf, bereichKopf, rows, tile } from './std.mjs';

const mix = (hex, a) => { const v = [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16)); return `rgba(${v.join(', ')}, ${a})`; };
const W = (a) => `rgba(255, 255, 255, ${a})`;
const statusHell = status({ ink: '#FFFFFF' });
const strich = (p, size, color, sw = 1.9) => `<svg aria-hidden="true" width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="${color}" stroke-width="${sw}" stroke-linejoin="round" stroke-linecap="round" style="display: block; flex: none"><path d="${p}"></path></svg>`;
const STIFT = 'M19 12.5V18A2 2 0 0 1 17 20H6A2 2 0 0 1 4 18V7A2 2 0 0 1 6 5H11.5M9.5 14.5L10 11.7L18 3.7A1.6 1.6 0 0 1 20.3 6L12.3 14Z';
const KORB = 'M5 7H19M9.5 7V4.8H14.5V7M7 7L7.8 19.5H16.2L17 7M10.4 10.5V16M13.6 10.5V16';

const ZAEHLER = { t: 'Zählerstand melden', m: 'Haushalt, So., 20. Dez.', c: 'hau', i: 'list', d: '−2' };
const PAKET = { t: 'Paket zurückschicken', m: 'Persönlich, Mo., 21. Dez.', c: 'per', i: 'gift', d: '−1' };
const ueberfaellig = (t) => `<h2 style="margin: 0; padding: 16px 4px 7px; display: flex; align-items: baseline; gap: 14px; ${S(620, 14, 18)}; color: ${t.over}"><span style="flex: 1 1 0">Überfällig</span><button style="${B} ${S(560, 14, 18)}; color: ${t.accent}">Alles auf heute</button><span style="${num} font-weight: 500; color: ${t.ink2}">3</span></h2>`;
const grund = (t, c) => `${status(t)}
${datumKopf(t)}
<div style="margin-top: 14px">${seg(t, ['Alles', 'Listen'], 0)}</div>
${sum(t, [[3, 'Überfällig', true], [2, 'Heute'], [4, 'In 7 Tagen']])}
${ueberfaellig(t)}${rows(t, c, [E.filter, ZAEHLER, PAKET])}
${sec(t, 'Heute', 2)}${rows(t, c, [E.plants, E.school])}
${entry(t)}${tabs(t, 0)}`;

/** „Alles auf heute“ steht nur da, wenn mindestens zwei Aufgaben überfällig sind. */
export function allesAufHeute(k, mode) {
  const t = THEMES[k][mode];
  return board({ title: 'Überfälliges mit einem Tipp auf heute', root: root(t), body: grund(t, LC[mode]) });
}

/** Lange auf eine Aufgabe drücken, dann „Verschieben“. */
export function verschieben(k, mode) {
  const t = THEMES[k][mode], c = LC[mode];
  const wahl = (n, d) => `<div style="padding: 0 18px"><div style="padding: 9px 0; border-bottom: 1px solid ${t.line}"><div style="${S(520, 16.5, 21)}">${n}</div><div style="${S(450, 13, 17, num)}; color: ${t.ink2}">${d}</div></div></div>`;
  return board({ title: 'Lange drücken, dann Verschieben', root: root(t), body: `${grund(t, c)}
<div aria-hidden="true" style="position: absolute; inset: 0; background: rgba(12, 18, 28, 0.42)"></div>
<div style="position: absolute; left: 16px; right: 16px; top: 338px; border-radius: 16px; background: ${t.card}; overflow: hidden; box-shadow: 0 14px 40px rgba(0,0,0,0.28)">${row(t, c.hau, ZAEHLER, true)}</div>
<div style="position: absolute; left: 16px; top: 410px; width: 256px; border-radius: 20px; background: ${t.card}; overflow: hidden; box-shadow: 0 14px 40px rgba(0,0,0,0.28)">
<div style="display: flex; align-items: center; justify-content: space-between; padding: 12px 18px 11px; border-bottom: 1px solid ${t.line}; ${S(640, 15, 20)}"><span>Verschieben</span>${strich('M6 9.5L12 15.5L18 9.5', 16, t.ink2, 2.4)}</div>
${wahl('Heute', 'Di., 22. Dez.')}${wahl('Morgen', 'Mi., 23. Dez.')}${wahl('Wochenende', 'Sa., 26. Dez.')}${wahl('Nächste Woche', 'Mo., 28. Dez.')}
<div style="display: flex; align-items: center; justify-content: space-between; padding: 0 18px; height: 48px; ${S(520, 16.5, 21)}"><span>Datum wählen …</span>${R('calendar', 20, t.ink, 1.7)}</div>
</div>` });
}

/** 30 Tage zum Zurückholen, unter „Daten und Sicherung“. */
export function geloescht(k, mode) {
  const t = THEMES[k][mode];
  const l = (n, d, last) => `<div style="padding: 0 14px"><div style="min-height: 62px; display: flex; align-items: center; gap: 12px; border-bottom: ${last ? 0 : 1}px solid ${t.line}; box-sizing: border-box"><span style="flex: 1 1 0; min-width: 0"><span style="display: block; ${S(600, 16, 21)}">${n}</span><span style="display: block; ${S(450, 13, 17, num)}; color: ${t.ink2}">${d}</span></span><button style="${B} ${S(560, 15, 20)}; color: ${t.accent}">Zurückholen</button></div></div>`;
  const mehr = strich('M12 20.5A8.5 8.5 0 1 0 12 3.5A8.5 8.5 0 0 0 12 20.5ZM8.2 12H8.21M12 12H12.01M15.8 12H15.81', 23, t.accent, 2);
  return board({ title: 'Zuletzt gelöscht, 30 Tage lang', root: root(t), body: `${unter(t, 'Zuletzt gelöscht', mehr)}
<div style="margin-top: 10px">${card(t, l('Zahnarzt', 'Mi., 23. Dez., 10:30 · Noch 30 Tage') + l('Geschenk für Oma', 'Do., 24. Dez. · Noch 29 Tage') + l('Fahrrad zur Werkstatt', 'Noch 24 Tage') + l('Rauchmelder testen', 'So., 3. Jan. · Noch 11 Tage') + l('Bücher zurückgeben', 'Fr., 27. Nov. · Nur noch heute', true))}</div>
${klein(t, 'Zurückgeholtes steht wieder da wie vorher, samt Verlauf und auf Wunsch auch im Kalender. Eingeladene Gäste lassen sich nicht wiederherstellen.', 10)}
${tabs(t, 3)}` });
}

const AT = 'Arbeitstage';
/** Bereich „Arbeit“: Bis zum Termin zählen nur Arbeitstage (hier mit den Feiertagen in Berlin). */
export function arbeitstage() {
  const t = extra.arbeit.light, c = LC.light;
  return board({ title: 'Arbeit: nur Arbeitstage zählen', root: root(t), body: `${status(t)}
${bereichKopf(t, 1)}
<div style="margin-top: 14px">${seg(t, ['Alles', 'Listen'], 0)}</div>
${sum(t, [[0, 'Überfällig'], [2, 'Heute'], [3, 'In 7 Tagen']])}
${sec(t, 'Heute', 2)}${rows(t, c, [E.bill, E.meet])}
${sec(t, 'Nächste 7 Tage', 1)}${rows(t, c, [{ t: 'Angebot abgeben', m: 'Projekt Nord, Di., 29. Dez.', c: 'arb', i: 'list', d: '4', u: AT }])}
${sec(t, 'Nächste 30 Tage', 2)}${rows(t, c, [{ t: 'Präsentation vorbereiten', m: 'Verwaltung, Mo., 4. Jan.', c: 'fin', i: 'chart', d: '7', u: AT }, { t: 'Abnahme Projekt Süd', m: 'Do., 7. Jan., 10:00', c: 'fam', i: 'people', d: '10', u: AT, ev: true }])}
${entry(t)}${tabs(t, 0)}` });
}

/** Unterer Teil der Seite „Listen“ in den Einstellungen. */
export function arbeitstageEinstellen(k, mode) {
  const t = THEMES[k][mode], c = LC[mode];
  const auf = `<span style="display: flex; align-items: center; gap: 4px; ${S(480, 16, 20)}; color: ${t.ink2}">Berlin${strich('M8 9.5L12 5.5L16 9.5M8 14.5L12 18.5L16 14.5', 17, t.ink2, 2.2)}</span>`;
  const l = (n, col, i, v) => ({ kachel: tile(t, c[col], i, 28), n, v, r: schalter(t, true) });
  const kopf = (n) => `<h2 style="margin: 0; padding: 16px 4px 7px; ${S(620, 14, 18)}; color: ${t.ink2}">${n}</h2>`;
  return board({ title: 'Einstellungen, Listen: Arbeitstage und Feiertage', root: root(t), body: `${unter(t, 'Listen', R('plus', 23, t.accent, 2.2))}
${kopf('Eigene Listen')}${gruppe(t, [l('Persönlich', 'per', 'heart', 4), l('Haushalt', 'hau', 'house', 3), l('Projekt Nord', 'arb', 'list', 6), l('Verwaltung', 'fin', 'euro', 2)], 0)}
${klein(t, 'Antippen bearbeitet eine Liste, der Schalter blendet sie aus. Ausgeblendetes fehlt in der ganzen App, in Widgets und in der Zahl am App-Symbol. Nur die Suche findet es weiterhin.')}
${gruppe(t, [{ n: 'Privat und Arbeit trennen', d: 'Umschalter oben in der Übersicht', r: schalter(t, true) }, { n: 'Nur Arbeitstage zählen', d: 'Im Bereich Arbeit, ohne Wochenenden', r: schalter(t, true) }, { n: 'Feiertage', r: auf }], 18)}
${klein(t, 'Zu welchem Bereich eine Liste gehört, änderst du, indem du sie antippst. Umschalten kann auch ein Fokus: iPhone-Einstellungen, Fokus, einen Fokus wählen, „Filter hinzufügen“, Taskpilot.')}
${tabs(t, 3)}` });
}

/** Seite eines Fokus in den iPhone-Einstellungen, nur angedeutet. */
export function fokus() {
  const t = { ...THEMES.graphit.light, page: '#F1F1F5', card: '#FFFFFF', line: '#E2E2E8', ink: '#15161A', ink2: '#6D6E76', accent: '#2C6BD8', onAccent: '#FFFFFF' };
  const zeile = (l, n, d, r, last) => `<div style="padding: 0 16px; display: flex; align-items: center; gap: 12px">${l}<div style="flex: 1 1 0; min-height: ${d ? 60 : 50}px; display: flex; align-items: center; justify-content: space-between; gap: 10px; border-bottom: ${last ? 0 : 1}px solid ${t.line}; box-sizing: border-box"><span><span style="display: block; ${S(500, 16.5, 21)}">${n}</span>${d ? `<span style="display: block; ${S(450, 13.5, 17)}; color: ${t.ink2}">${d}</span>` : ''}</span>${r}</div></div>`;
  const pf = strich('M9 5.5L15.5 12L9 18.5', 15, t.ink2, 2.4);
  const kopf = (n) => `<h2 style="margin: 0; padding: 26px 16px 8px; ${S(600, 14, 18)}; color: ${t.ink2}">${n}</h2>`;
  return board({ title: 'iPhone-Einstellungen: Ein Fokus schaltet um', root: root(t), body: `${unter(t, 'Arbeiten', '', 'Fokus')}
<div style="margin-top: 22px; display: grid; place-items: center"><span style="width: 74px; height: 74px; border-radius: 37px; background: ${t.card}; display: grid; place-items: center">${strich('M4 9H20V18.5H4ZM9 9V6H15V9M4 13H20', 36, t.accent, 1.7)}</span></div>
<p style="margin: 14px 20px 0; text-align: center; ${S(450, 15, 21)}; color: ${t.ink2}">Geht der Fokus an, zeigt Taskpilot nur noch Arbeit. Geht er aus, steht wieder der vorige Bereich da.</p>
${kopf('Zeitplan')}<div style="border-radius: 18px; background: ${t.card}">${zeile(strich('M12 20.5A8.5 8.5 0 1 0 12 3.5A8.5 8.5 0 0 0 12 20.5ZM12 7.5V12L15 14', 24, t.ink2, 1.8), 'Montag bis Freitag', '08:00 bis 17:00', pf, true)}</div>
${kopf('Fokusfilter')}<div style="border-radius: 18px; background: ${t.card}">${zeile(app('treppe', 'marine', 'light', 34), 'Taskpilot', 'Nur Arbeit', pf)}${zeile(strich('M12 5V19M5 12H19', 24, t.accent, 2.2), `<span style="color: ${t.accent}">Filter hinzufügen</span>`, '', '', true)}</div>` });
}

const rundTaste = (p) => `<span style="width: 56px; height: 56px; border-radius: 28px; background: ${W(0.18)}; display: grid; place-items: center">${strich(p, 25, '#FFFFFF', 1.9)}</span>`;
const MIC = 'M12 3A3 3 0 0 1 15 6V11A3 3 0 0 1 9 11V6A3 3 0 0 1 12 3ZM5.5 11A6.5 6.5 0 0 0 18.5 11M12 17.5V21';
const LEUTE = 'M9 11A3.2 3.2 0 1 0 9 4.6A3.2 3.2 0 0 0 9 11ZM3 19.5C3 16 5.5 14 9 14S15 16 15 19.5M15.5 4.9A3 3 0 0 1 15.5 10.7M17 14.3C19.5 14.9 21 16.8 21 19.5';
/** Sperrbildschirm: Countdown in den letzten Stunden vor dem Termin, unten die beiden Tasten. */
export function sperrbildschirm() {
  const t = THEMES.marine.light, rest = 78 / 120;
  return board({ title: 'Sperrbildschirm mit Countdown und Tasten', root: `background: linear-gradient(170deg, #4A6480 0%, #26405A 46%, #101C2A 100%); color: #FFFFFF; padding: 62px 14px 0; font-family: ${F.sans}`, body: `
<div style="text-align: center; ${S(560, 18, 23)}; opacity: 0.94">Dienstag, 22. Dezember</div>
<div aria-hidden="true" style="margin-top: 0; text-align: center; ${S(640, 94, 104, num)}; letter-spacing: -0.045em">15:42</div>
<div style="position: absolute; left: 14px; right: 14px; bottom: 140px; border-radius: 24px; padding: 16px; box-sizing: border-box; background: ${t.main}; color: ${t.onMain}">
  <div style="display: flex; align-items: center; gap: 12px"><span style="flex: none; width: 26px; display: grid; place-items: center">${strich(LEUTE, 25, t.sand, 2)}</span><span style="flex: 1 1 0; min-width: 0"><span style="display: block; ${S(640, 17, 22)}">Weihnachtsfeier Schule</span><span style="display: block; margin-top: 1px; ${S(450, 13.5, 18, num)}; color: ${mix(t.onMain, 0.8)}">17:00 · Aula</span></span><span style="flex: none; width: 112px; text-align: right; ${S(640, 28, 34, num)}">1:18:24</span></div>
  <div style="margin-top: 13px; height: 5px; border-radius: 3px; background: ${mix(t.onMain, 0.22)}"><span style="display: block; width: ${Math.round(rest * 100)}%; height: 5px; border-radius: 3px; background: ${t.sand}"></span></div>
</div>
<div style="position: absolute; left: 46px; right: 46px; bottom: 44px; display: flex; justify-content: space-between">${rundTaste(STIFT)}${rundTaste(MIC)}</div>
<div aria-hidden="true" style="position: absolute; left: 126px; bottom: 9px; width: 138px; height: 5px; border-radius: 3px; background: ${W(0.85)}"></div>` });
}

/** Kontrollzentrum: Die übrigen Felder sind nur angedeutet. */
export function kontrollzentrum() {
  const feld = (w, h, r) => `<span style="grid-column: span ${w}; grid-row: span ${h}; border-radius: ${r}px; background: ${W(0.12)}"></span>`;
  const taste = (p, n, x) => `<span style="grid-column: span 4; display: flex; align-items: center; gap: 14px; padding: 0 14px; border-radius: 37px; background: #FFFFFF; color: #15263B"><span style="flex: none; width: 46px; height: 46px; border-radius: 23px; background: #1C4172; display: grid; place-items: center">${strich(p, 23, '#FFFFFF', 2)}</span><span><span style="display: block; ${S(640, 17, 22)}">${n}</span><span style="display: block; ${S(450, 13.5, 18)}; color: #5B6674">${x}</span></span></span>`;
  return board({ title: 'Kontrollzentrum mit zwei Tasten', root: `background: linear-gradient(165deg, #5B6F86 0%, #34495F 45%, #1A2735 100%); color: #FFFFFF; padding: 62px 24px 0; font-family: ${F.sans}`, body: `
<div style="display: flex; justify-content: space-between; align-items: center">${strich('M12 5V19M5 12H19', 28, '#FFFFFF', 2.2)}<span style="${S(560, 15, 20)}; opacity: 0.9">Steuerelemente</span><span style="width: 28px"></span></div>
<div style="margin-top: 26px; display: grid; grid-template-columns: repeat(4, 1fr); grid-auto-rows: 74px; gap: 14px">
${feld(2, 2, 36)}${feld(2, 2, 36)}
${taste(STIFT, 'Neuer Eintrag', 'öffnet das Schreibfeld')}
${taste(MIC, 'Einsprechen', 'öffnet es und hört gleich zu')}
${feld(1, 2, 32)}${feld(1, 2, 32)}${feld(1, 1, 37)}${feld(1, 1, 37)}${feld(1, 1, 37)}${feld(1, 1, 37)}
</div>
<p style="margin: 30px 6px 0; ${S(480, 14.5, 21)}; opacity: 0.86">Hinzufügen: oben auf das Plus, dann „Steuerelement hinzufügen“ und Taskpilot wählen. In der schmalen Fassung steht nur das Symbol da.</p>` });
}

/** Suche auf dem Home-Bildschirm: Treffer aus Taskpilot, ein Tipp öffnet den Eintrag. */
export function suche() {
  const l = (n, d, last) => `<div style="display: flex; align-items: center; gap: 13px; padding: 0 14px">${app('treppe', 'marine', 'light', 40)}<span style="flex: 1 1 0; min-width: 0; padding: 11px 0; border-bottom: ${last ? 0 : 1}px solid ${W(0.14)}"><span style="display: block; ${S(620, 16.5, 21)}">${n}</span><span style="display: block; ${S(450, 13.5, 18, num)}; color: ${W(0.74)}; white-space: nowrap; overflow: hidden; text-overflow: ellipsis">${d}</span></span></div>`;
  return board({ title: 'Suche auf dem iPhone', root: `background: linear-gradient(165deg, #5B6F86 0%, #34495F 45%, #1A2735 100%); color: #FFFFFF; padding: 62px 16px 0; font-family: ${F.sans}`, body: `${statusHell}
<div style="display: flex; align-items: center; gap: 10px; height: 46px; padding: 0 14px; border-radius: 15px; background: ${W(0.18)}">${strich('M10.5 17A6.5 6.5 0 1 0 10.5 4A6.5 6.5 0 0 0 10.5 17ZM15.3 15.3L20 20', 21, W(0.8), 2)}<span style="${S(520, 17.5, 22)}">zahnarzt</span><span style="width: 2px; height: 22px; margin-left: -7px; background: #FFFFFF"></span></div>
<h2 style="margin: 0; padding: 26px 6px 9px; ${S(620, 14, 18)}; color: ${W(0.8)}">Taskpilot</h2>
<div style="border-radius: 20px; background: ${W(0.13)}">${l('Zahnarzt', 'Mi., 23. Dez., 10:30 · Kantstraße 12 · Familie')}${l('Zahnarzt Lena', 'Mo., 28. Dez., 09:15 · Familie')}${l('Rechnung Zahnarzt einreichen', 'Ohne Termin · Finanzen', true)}</div>
<h2 style="margin: 0; padding: 26px 6px 9px; ${S(620, 14, 18)}; color: ${W(0.8)}">Weitere Treffer</h2>
<div style="border-radius: 20px; background: ${W(0.08)}; height: 176px"></div>` });
}

/** Einstellungen, Mitteilungen: Einträge aus Kalender und Erinnerungen, „Sperrbildschirm“. */
export function mitteilungen(k, mode) {
  const t = THEMES[k][mode];
  const wahl = (x) => `<span style="display: flex; align-items: center; gap: 4px; ${S(480, 16, 20)}; color: ${t.ink2}; white-space: nowrap">${x}${strich('M8 9.5L12 5.5L16 9.5M8 14.5L12 18.5L16 14.5', 17, t.ink2, 2.2)}</span>`;
  const zeit = `<span style="padding: 6px 11px; border-radius: 8px; background: ${t.fill}; ${S(480, 16, 20, num)}">09:00</span>`;
  const kopf = (n) => `<h2 style="margin: 0; padding: 16px 4px 7px; ${S(620, 14, 18)}; color: ${t.ink2}">${n}</h2>`;
  const wert = (x) => `<span style="max-width: 150px; text-align: right; ${S(460, 15, 19)}; color: ${t.ink2}">${x}</span>`;
  return board({ title: 'Einstellungen, Mitteilungen', root: root(t), body: `${unter(t, 'Mitteilungen')}
<div style="margin-top: 8px; display: flex; align-items: center; gap: 12px; height: 50px; padding: 0 14px; border-radius: 14px; background: ${t.card}; ${S(520, 16, 20)}; color: ${t.good}">${strich('M12 20.5A8.5 8.5 0 1 0 12 3.5A8.5 8.5 0 0 0 12 20.5ZM8.4 12.3L11 14.8L15.8 9.6', 22, t.good, 2)}Mitteilungen sind erlaubt</div>
${kopf('Vorschlag für neue Einträge')}${gruppe(t, [{ n: 'Uhrzeit', r: zeit }, { n: 'Ganztägige Termine', v: wert('Am Tag selbst, 1 Tag vorher') }, { n: 'Termine mit Uhrzeit', v: wert('Zum Termin, 1 Stunde vorher') }], 0)}
${klein(t, 'Die Uhrzeit gilt für ganztägige Termine. Pro Eintrag kannst du beides ändern.')}
${kopf('Einträge aus Kalender und Erinnerungen')}${gruppe(t, [{ n: 'Auch in Taskpilot erinnern', r: schalter(t, false) }], 0)}
${klein(t, 'Aus: Nur Kalender und Erinnerungen melden sich, so wie du es dort eingestellt hast.<br>An: Taskpilot erinnert zusätzlich, manchmal doppelt.<br>Gilt für neue Einträge von dort. An deine eigenen erinnert Taskpilot immer.')}
${kopf('Sperrbildschirm')}${gruppe(t, [{ n: 'Countdown', r: wahl('Mit Mitteilung') }], 0)}
${klein(t, 'Läuft in den letzten 2 Stunden vor einem Termin mit Uhrzeit. Es läuft immer nur einer. „Alle Termine“ nimmt auch die aus verbundenen Kalendern.')}
${gruppe(t, [{ n: 'Überfälliges täglich melden', r: schalter(t, true) }, { n: 'Tagesübersicht', r: schalter(t, false) }, { n: 'Zahl am App-Symbol', r: schalter(t, true) }], 16)}
${tabs(t, 3)}` });
}
