import { F, ic, board } from './lib.mjs';
import { svg } from './logos.mjs';
export const T = {
  light: { bg: '#F4F6F7', surface: '#FFFFFF', raised: '#E6EAED', line: '#D3D9DD', ink: '#1A2228', ink2: '#55626D', accent: '#1C5D69', on: '#FFFFFF', over: '#A32E1C' },
  dark: { bg: '#11161A', surface: '#192025', raised: '#253037', line: '#323E47', ink: '#EAEFF2', ink2: '#A0AEB8', accent: '#7EC3CF', on: '#0B1B1F', over: '#F2917F' }
};
const A = (w, s, l) => `font: ${w} ${s}px/${l}px ${F.sans}`;
const M = (w, s, l) => `font: ${w} ${s}px/${l}px ${F.mono}`;
const ITEMS = [
  ['19.12.', 'Angebot prüfen', 'Projekt A', '−3 T', 'over'],
  ['22.12.', 'Rechnung freigeben', 'Verwaltung', 'heute', 'today'],
  ['22.12.', 'Protokoll abstimmen', 'Projekt B', 'heute', 'today'],
  ['29.12.', 'Planstand verschicken', 'Projekt A', '7 T', ''],
  ['05.01.', 'Abnahme vorbereiten', 'Projekt B', '14 T', ''],
  ['08.01.', 'Fortbildung anmelden', 'Verwaltung', '17 T', ''],
  ['ohne', 'Vorlagen aufräumen', 'Verwaltung', '–', '']
];
const sw = (t, act) => `<div style="display: flex; border: 1px solid ${t.line}; background: ${t.surface}; border-radius: 4px; padding: 2px">${['Privat', 'Arbeit'].map((n, i) => `<button style="appearance: none; border: 0; height: 32px; padding: 0 12px; border-radius: 3px; background: ${i === act ? t.ink : 'transparent'}; color: ${i === act ? t.bg : t.ink2}; ${A(600, 13, 16)}">${n}</button>`).join('')}</div>`;
const tabs = (t, act) => `
<nav style="position: absolute; left: 0; right: 0; bottom: 0; height: 80px; display: flex; background: ${t.surface}; border-top: 1px solid ${t.line}">
${[['Übersicht', 'check2'], ['Kalender', 'calendar'], ['Statistik', 'chart'], ['Einstellungen', 'sliders']].map(([n, i], k) => `<button style="appearance: none; border: 0; background: transparent; padding: 10px 0 0; flex: 1 1 0; display: flex; flex-direction: column; align-items: center; gap: 4px; color: ${k === act ? t.accent : t.ink2}; ${A(k === act ? 650 : 500, 11, 14)}">${ic(i, 22, k === act ? t.accent : t.ink2, 1.6)}${n}</button>`).join('')}
</nav>`;
export function zeit() {
  const t = T.light;
  const k = (n, v, c, b) => `<div style="flex: 1 1 0; padding: 10px 12px; border-left: ${b ? 1 : 0}px solid ${t.line}"><div style="${A(650, 22, 26)}; color: ${c ?? t.ink}">${v}</div><div style="${A(500, 12, 16)}; color: ${t.ink2}">${n}</div></div>`;
  return board({
    title: 'Arbeit – Zeit, hell', root: `background: ${t.bg}; color: ${t.ink}; padding: 58px 20px 0; font-family: ${F.sans}`, body: `
<header style="display: flex; align-items: center; justify-content: space-between"><div><h1 style="margin: 0; ${A(650, 26, 32)}; letter-spacing: -0.02em">Arbeit</h1><div style="${A(500, 13, 18)}; color: ${t.ink2}">Dienstag, 22. Dezember, KW 52</div></div>${sw(t, 1)}</header>
<div style="display: flex; gap: 22px; margin-top: 16px; border-bottom: 1px solid ${t.line}">${['Zeit', 'Listen', 'Alles'].map((n, i) => `<button style="appearance: none; border: 0; border-bottom: 2px solid ${i === 0 ? t.accent : 'transparent'}; padding: 0 0 2px; height: 42px; background: transparent; color: ${i === 0 ? t.ink : t.ink2}; ${A(i === 0 ? 650 : 500, 15, 20)}">${n}</button>`).join('')}</div>
<div style="display: flex; margin-top: 14px; background: ${t.surface}; border: 1px solid ${t.line}; border-radius: 4px">${k('überfällig', 1, t.over)}${k('heute', 2, null, 1)}${k('7 Tage', 1, null, 1)}${k('offen', 12, null, 1)}</div>
<div style="margin-top: 14px; background: ${t.surface}; border: 1px solid ${t.line}; border-radius: 4px">
  <div style="display: grid; grid-template-columns: 56px 1fr 48px 34px; align-items: center; height: 32px; padding: 0 6px 0 12px; border-bottom: 1px solid ${t.line}; ${A(600, 12, 16)}; color: ${t.ink2}"><span>Frist</span><span>Vorgang</span><span style="text-align: right">Rest</span><span></span></div>
  ${ITEMS.map(([d, n, p, r, s], i) => `<div style="display: grid; grid-template-columns: 56px 1fr 48px 34px; align-items: center; height: 54px; padding: 0 6px 0 12px; border-bottom: ${i === ITEMS.length - 1 ? 0 : 1}px solid ${t.line}"><span style="${M(500, 13, 18)}; color: ${s === 'over' ? t.over : t.ink2}">${d}</span><span style="min-width: 0"><span style="display: block; ${A(550, 15, 19)}; white-space: nowrap; overflow: hidden; text-overflow: ellipsis">${n}</span><span style="display: block; ${A(450, 12, 16)}; color: ${t.ink2}">${p}</span></span><span style="text-align: right; ${M(600, 13, 18)}; color: ${s === 'over' ? t.over : t.ink}">${r}</span><button aria-label="Erledigen" style="appearance: none; border: 0; background: transparent; padding: 0; width: 34px; height: 44px; display: grid; place-items: center end"><span style="width: 18px; height: 18px; box-sizing: border-box; border: 1.5px solid ${t.ink2}; border-radius: 2px; margin-right: 6px"></span></button></div>`).join('')}
</div>
<div style="position: absolute; left: 20px; right: 20px; bottom: 92px; height: 48px; display: flex; background: ${t.surface}; border: 1px solid ${t.line}; border-radius: 4px; box-sizing: border-box"><button style="appearance: none; border: 0; flex: 1 1 0; padding: 0 12px; display: flex; align-items: center; gap: 10px; background: transparent; color: ${t.ink2}; ${A(500, 15, 20)}">${ic('plus', 19, t.accent, 2)}Neuer Eintrag</button><button aria-label="Einsprechen" style="appearance: none; border: 0; border-left: 1px solid ${t.line}; background: transparent; padding: 0; width: 50px; display: grid; place-items: center">${ic('mic', 20, t.accent, 1.8)}</button></div>
${tabs(t, 0)}`
  });
}
export function einstellungen() {
  const t = T.dark;
  const tog = (on) => `<span aria-hidden="true" style="flex: none; width: 46px; height: 26px; border-radius: 4px; background: ${on ? t.accent : t.raised}; padding: 3px; box-sizing: border-box; display: flex; justify-content: ${on ? 'flex-end' : 'flex-start'}"><span style="width: 20px; height: 20px; border-radius: 2px; background: ${on ? t.on : t.ink2}"></span></span>`;
  const line = (n, s, r, last) => `<button style="appearance: none; border: 0; border-bottom: ${last ? 0 : 1}px solid ${t.line}; width: 100%; text-align: left; min-height: 56px; padding: 9px 14px; display: flex; align-items: center; justify-content: space-between; gap: 14px; background: transparent; color: ${t.ink}"><span><span style="display: block; ${A(550, 15, 20)}">${n}</span>${s ? `<span style="display: block; ${A(450, 12.5, 16)}; color: ${t.ink2}">${s}</span>` : ''}</span>${r}</button>`;
  const val = (v) => `<span style="flex: none; ${A(500, 15, 20)}; color: ${t.accent}">${v}</span>`;
  const grp = (h, inner) => `<h2 style="margin: 18px 0 7px; ${A(600, 13, 16)}; color: ${t.ink2}">${h}</h2><div style="background: ${t.surface}; border: 1px solid ${t.line}; border-radius: 4px">${inner}</div>`;
  const app = (k, on) => `<span style="display: block; width: 50px; height: 50px; padding: 3px; border: 2px solid ${on ? t.accent : 'transparent'}; border-radius: 15px"><span style="display: block; width: 50px; height: 50px; border-radius: 11px; overflow: hidden">${svg(k, 'light', 50).replace('xmlns="http://www.w3.org/2000/svg" ', '').replace('<svg ', '<svg aria-hidden="true" style="display: block" ')}</span></span>`;
  return board({
    title: 'Einstellungen – Darstellung, dunkel', root: `background: ${t.bg}; color: ${t.ink}; padding: 58px 20px 0; font-family: ${F.sans}`, body: `
<h1 style="margin: 0; ${A(650, 26, 32)}; letter-spacing: -0.02em">Darstellung</h1>
${grp('Stil und Symbol', `<div style="display: flex; justify-content: space-between; padding: 12px 10px">${['kante', 'blaupause', 'messwerk', 'abfahrt', 'raster'].map((k, i) => app(k, i === 0)).join('')}</div>`)}
${grp('Hell oder dunkel', `<div style="display: flex; padding: 4px">${['System', 'Hell', 'Dunkel'].map((n, i) => `<button style="appearance: none; border: 0; flex: 1 1 0; height: 40px; border-radius: 3px; background: ${i === 2 ? t.ink : 'transparent'}; color: ${i === 2 ? t.bg : t.ink}; ${A(600, 14, 18)}">${n}</button>`).join('')}</div>`)}
${grp('Privat und Arbeit', line('Umschalter anzeigen', 'Wechselt oben in der Übersicht zwischen Privat und Arbeit', tog(true)) + line('Listen zuordnen', 'Welche Liste gehört wohin?', ic('chev', 15, t.ink2, 2), true))}
${grp('Beim Öffnen', line('Schreibfeld sofort zeigen', 'Lostippen oder das Feld wegtippen', tog(true)) + line('Startansicht', '', val('Zeit'), true))}
${grp('Sprache', line('Sprache der App', '', val('Deutsch'), true))}
${tabs(t, 3)}`
  });
}
