import { F, ic, board, D, LISTS, WEEKS } from './lib.mjs';
import { symbolBoard } from './v1_kante.mjs';

export const T = {
  light: { bg: '#F5F8FB', grid: '#E3EBF2', surface: '#FFFFFF', line: '#9DB6CC', ink: '#0B2C4D', ink2: '#48637D', accent: '#0A5AA8', on: '#FFFFFF', over: '#BC2A14', today: '#0A5AA8' },
  dark: { bg: '#0A2C4E', grid: '#133C63', surface: '#0E3459', line: '#4F7FA8', ink: '#EFF7FE', ink2: '#AECBE4', accent: '#8FD0FF', on: '#08233F', over: '#FFA08C', today: '#8FD0FF' }
};
const paper = (t) => `background-color: ${t.bg}; background-image: linear-gradient(${t.grid} 1px, transparent 1px), linear-gradient(90deg, ${t.grid} 1px, transparent 1px); background-size: 26px 26px; background-position: -1px -1px;`;
const M = (w, s) => `font: ${w} ${s}/${Math.round(s.replace('px', '') * 1.4)}px ${F.mono}`;

// Schriftfeld wie auf einem Plan
const head = (t, act, title = 'Restzeit') => {
  const tabs = ['Zeit', 'Listen', 'Alles'];
  return `<header style="border: 1.5px solid ${t.ink}; background: ${t.bg}">
  <div style="display: flex; align-items: stretch">
    <h1 style="margin: 0; flex: 1 1 0; padding: 9px 12px 8px; font: 700 28px/34px ${F.sans}; letter-spacing: -0.02em">${title}</h1>
    <div style="border-left: 1px solid ${t.ink}; padding: 8px 12px; ${M(500, '12px')}; color: ${t.ink2}">Datum<br><span style="color: ${t.ink}; font-weight: 600">22.12.2026</span></div>
    <button aria-label="Suchen" style="appearance: none; border: 0; border-left: 1px solid ${t.ink}; background: transparent; padding: 0; width: 50px; display: grid; place-items: center">${ic('search', 21, t.ink, 1.5)}</button>
  </div>
  ${act === null ? '' : `<div style="display: flex; border-top: 1px solid ${t.ink}">${tabs.map((n, i) => `<button style="appearance: none; border: 0; border-left: ${i ? 1 : 0}px solid ${t.ink}; flex: 1 1 0; height: 40px; background: ${i === act ? t.ink : 'transparent'}; color: ${i === act ? t.bg : t.ink}; ${M(600, '13px')}">${n}</button>`).join('')}</div>`}
</header>`;
};

// Achse mit Kreis, wie im Grundriss
const sec = (t, letter, name, n, color) => `<div style="display: flex; align-items: center; gap: 10px; margin-top: 16px; color: ${color ?? t.ink}"><span style="width: 24px; height: 24px; box-sizing: border-box; border: 1.5px solid currentColor; border-radius: 50%; display: grid; place-items: center; background: ${t.bg}; ${M(600, '12px')}">${letter}</span><span style="${M(600, '13px')}">${name}</span><span style="flex: 1 1 0; height: 0; border-top: 1.5px dashed currentColor; opacity: .55"></span><span style="${M(500, '13px')}">${n}</span></div>`;

// Maßkette: Länge entspricht der verbleibenden Zeit
export const dim = (t, w, label, color, h = 22) => `
<div style="position: relative; width: ${w}px; height: ${h}px; margin-top: 4px">
  <svg aria-hidden="true" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" style="display: block"><path d="M0 14H${w}M5 5V20M${w - 5} 5V20" stroke="${color}" stroke-width="1" fill="none"></path><path d="M0 19L10 9M${w - 10} 19L${w} 9" stroke="${color}" stroke-width="2" fill="none"></path></svg>
  <div style="position: absolute; left: 0; right: 0; top: 4px; display: flex; justify-content: center"><span style="padding: 0 7px; background: ${t.bg}; color: ${color}; ${M(600, '13px').replace('/18px', '/19px')}">${label}</span></div>
</div>`;

const box = (t) => `<button aria-label="Erledigen" style="appearance: none; border: 0; background: transparent; padding: 0; width: 28px; height: 44px; display: grid; place-items: center; flex: none"><span style="display: block; width: 21px; height: 21px; box-sizing: border-box; border: 1.5px solid ${t.ink}; background: ${t.bg}"></span></button>`;

const row = (t, x, w, label, color) => `
<div style="display: flex; gap: 12px; align-items: flex-start; padding-top: 8px">
  <div style="width: 34px; height: 34px; margin-top: 3px; box-sizing: border-box; flex: none; border: 1.25px solid ${t.ink}; background: ${t.bg}; display: grid; place-items: center">${ic(x.i, 20, t.ink, 1.4)}</div>
  <div style="flex: 1 1 0; min-width: 0">
    <div style="display: flex; justify-content: space-between; align-items: baseline; gap: 8px"><span style="font: 600 16px/20px ${F.sans}; white-space: nowrap">${x.t}</span></div>
    <div style="${M(400, '12px')}; color: ${t.ink2}; white-space: nowrap; overflow: hidden; text-overflow: ellipsis">${x.m}${x.l ? ' / ' + x.l : ''}</div>
    ${label ? dim(t, w, label, color ?? t.ink) : ''}
  </div>
  ${x.ev ? '' : box(t)}
</div>`;

const entry = (t) => `
<div style="position: absolute; left: 20px; right: 20px; bottom: 90px; height: 48px; display: flex; border: 1.5px solid ${t.ink}; background: ${t.surface}; box-sizing: border-box">
  <button style="appearance: none; border: 0; flex: 1 1 0; padding: 0 12px; display: flex; align-items: center; gap: 10px; background: transparent; color: ${t.ink2}; ${M(500, '14px')}">${ic('plus', 20, t.ink, 1.6)}Neuer Eintrag</button>
  <button aria-label="Einsprechen" style="appearance: none; border: 0; border-left: 1.5px solid ${t.ink}; padding: 0; width: 52px; display: grid; place-items: center; background: ${t.ink}">${ic('mic', 21, t.bg, 1.6)}</button>
</div>`;

const tabs = (t, act) => `
<nav style="position: absolute; left: 0; right: 0; bottom: 0; height: 78px; display: flex; background: ${t.bg}; border-top: 1.5px solid ${t.ink}">
${[['Übersicht', 'hourglass'], ['Kalender', 'calendar'], ['Statistik', 'chart'], ['Einstellungen', 'sliders']].map(([n, i], k) => `<button style="appearance: none; border: 0; border-left: ${k ? 1 : 0}px solid ${t.line}; background: ${k === act ? t.ink : 'transparent'}; color: ${k === act ? t.bg : t.ink}; padding: 9px 0 0; height: 56px; flex: 1 1 0; display: flex; flex-direction: column; align-items: center; gap: 4px; font: 500 11px/14px ${F.sans}">${ic(i, 21, k === act ? t.bg : t.ink, 1.4)}${n}</button>`).join('')}
</nav>`;

const root = (t) => `${paper(t)} color: ${t.ink}; padding: 58px 20px 0; font-family: ${F.sans}`;

export function zeit(m) {
  const t = T[m];
  return board({
    title: `Blaupause – Zeit, ${m === 'light' ? 'hell' : 'dunkel'}`, root: root(t), body: `
${head(t, 0)}
${sec(t, 'N', 'Neu angelegt', 1, t.accent)}
${row(t, D.fresh)}
${sec(t, '!', 'Überfällig', 1, t.over)}
${row(t, D.filter, 96, '−3 T', t.over)}
${sec(t, 'A', 'Heute', 1)}
${row(t, D.plants, 92, 'heute', t.accent)}
${sec(t, 'B', 'Nächste 30 Tage', 2)}
${row(t, D.concert, 168, '9 T')}
${row(t, D.smoke, 226, '12 T')}
${entry(t)}
${tabs(t, 0)}`
  });
}

export function listen(m) {
  const t = T[m];
  const tile = (n, k, i, c, br) => `<button style="appearance: none; border: 0; ${br}; text-align: left; height: 74px; padding: 10px 12px; display: flex; flex-direction: column; justify-content: space-between; background: ${t.surface}; color: ${c}"><span style="width: 100%; display: flex; justify-content: space-between; align-items: center">${ic(i, 22, c, 1.5)}<span style="font: 700 25px/26px ${F.sans}; letter-spacing: -0.02em">${k}</span></span><span style="${M(500, '13px')}; color: ${t.ink}">${n}</span></button>`;
  const lrow = (x, i) => `<div style="display: flex; align-items: center; gap: 12px; height: 52px; border-bottom: 1px solid ${t.line}"><div style="width: 32px; height: 32px; box-sizing: border-box; border: 1.25px solid ${t.ink}; display: grid; place-items: center; background: ${t.bg}">${ic(x.i, 18, t.ink, 1.4)}</div><div style="flex: 1 1 0; font: 600 16px/20px ${F.sans}">${x.n}</div>${x.link ? `<div style="display: flex; align-items: center; gap: 6px; ${M(400, '12px')}; color: ${t.ink2}">${ic('sync', 14, t.ink2, 1.5)}${x.link}</div>` : ''}<div style="${M(600, '15px')}; min-width: 14px; text-align: right">${x.k}</div>${ic('chev', 14, t.ink2, 1.6)}</div>`;
  return board({
    title: `Blaupause – Listen, ${m === 'light' ? 'hell' : 'dunkel'}`, root: root(t), body: `
${head(t, 1)}
<div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 0; margin-top: 16px; border: 1.5px solid ${t.ink}">
${tile('Heute', 1, 'clock', t.ink, `border-right: 1px solid ${t.line}; border-bottom: 1px solid ${t.line}`)}${tile('Überfällig', 1, 'warn', t.over, `border-bottom: 1px solid ${t.line}`)}${tile('Ohne Termin', 1, 'tray', t.ink, `border-right: 1px solid ${t.line}`)}${tile('Alles', 16, 'list', t.ink, '')}
</div>
${sec(t, 'L', 'Meine Listen', 5)}
<div style="margin-top: 4px">${LISTS.map(lrow).join('')}</div>
${entry(t)}
${tabs(t, 0)}`
  });
}

export function statistik(m) {
  const t = T[m];
  const H = 84, max = 3;
  const bars = WEEKS.map(([d, n], i) => `<div style="flex: 1 1 0; display: flex; flex-direction: column; align-items: center; justify-content: flex-end; gap: 4px"><div style="${M(600, '12px')}">${n}</div><div style="width: 100%; height: ${(n / max) * H}px; box-sizing: border-box; border: 1.25px solid ${t.ink}; background: ${i === 0 ? t.ink : `repeating-linear-gradient(135deg, ${t.ink2} 0 1px, ${t.bg} 1px 6px)`}"></div><div style="height: 16px; white-space: nowrap; ${M(400, '11px')}; color: ${t.ink2}">${i % 2 ? "" : d}</div></div>`).join('');
  const k = (n, v, c, b) => `<div style="flex: 1 1 0; padding: 9px 12px; border-left: ${b ? 1 : 0}px solid ${t.line}"><div style="font: 700 24px/28px ${F.sans}; color: ${c ?? t.ink}">${v}</div><div style="${M(400, '12px')}; color: ${t.ink2}">${n}</div></div>`;
  return board({
    title: `Blaupause – Statistik, ${m === 'light' ? 'hell' : 'dunkel'}`, root: root(t), body: `
${head(t, null, 'Statistik')}
<section style="margin-top: 20px">
  <div style="display: flex; align-items: flex-end; justify-content: space-between"><div style="font: 700 56px/52px ${F.sans}; letter-spacing: -0.045em">82 %</div><div style="${M(400, '13px')}; text-align: right">pünktlich erledigt:<br><b style="font-weight: 600">9 von 11 Aufgaben</b></div></div>
  <div style="position: relative; margin-top: 10px; height: 34px">
    <svg aria-hidden="true" width="350" height="34" viewBox="0 0 350 34" style="display: block"><path d="M0 12H350M5 2V24M287 2V24M345 2V24" stroke="${t.ink}" stroke-width="1" fill="none"></path><path d="M0 17L10 7M282 17L292 7M340 17L350 7" stroke="${t.ink}" stroke-width="2" fill="none"></path></svg>
    <span style="position: absolute; left: 118px; top: 3px; padding: 0 6px; background: ${t.bg}; ${M(600, '13px')}">rechtzeitig</span>
    <span style="position: absolute; left: 293px; top: 18px; ${M(500, '11px')}; color: ${t.over}">zu spät</span>
  </div>
</section>
<div style="display: flex; margin-top: 10px; border: 1.5px solid ${t.ink}; background: ${t.surface}">${k('offen', 8)}${k('überfällig', 1, t.over, 1)}${k('erledigt', 6, null, 1)}</div>
${sec(t, '1', 'Was auf dich zukommt', 'pro Woche')}
<div style="display: flex; gap: 9px; align-items: flex-end; margin-top: 8px; height: 126px; border-bottom: 0">${bars}</div>
${sec(t, '2', 'Nach Liste', 11)}
<div style="display: grid; grid-template-columns: 88px 1fr 16px; gap: 9px 10px; align-items: center; margin-top: 10px; font: 600 13px/16px ${F.sans}">${LISTS.slice(0, 4).map((x, i) => `<span>${x.n}</span><span style="height: 12px; box-sizing: border-box; border: 1.25px solid ${t.ink}; width: ${(x.k / 4) * 100}%; background: ${i ? `repeating-linear-gradient(135deg, ${t.ink2} 0 1px, ${t.bg} 1px 5px)` : t.ink}"></span><span style="text-align: right; ${M(500, '13px')}">${x.k}</span>`).join('')}</div>
${sec(t, '3', 'Oft zu spät', 1)}
<div style="display: flex; justify-content: space-between; align-items: baseline; margin-top: 8px"><span style="font: 600 15px/20px ${F.sans}">Pflanzen gießen</span><span style="${M(400, '12px')}; color: ${t.ink2}">2 von 6, im Schnitt 1 Tag</span></div>
${tabs(t, 2)}`
  });
}

export const widgetS = (t) => `
<div style="position: relative; width: 158px; height: 158px; box-sizing: border-box; border-radius: 24px; overflow: hidden; ${paper(t)} color: ${t.ink}">
  <svg aria-hidden="true" width="158" height="158" viewBox="0 0 158 158" style="position: absolute; inset: 0">
    <defs><pattern id="bp-h" width="6" height="6" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><path d="M0 0V6" stroke="${t.ink}" stroke-width="1.6"></path></pattern></defs>
    <path d="M100 18H142V26L124 44L142 62V70H100V62L118 44L100 26Z" fill="none" stroke="${t.ink}" stroke-width="1.75"></path>
    <polygon points="109,33 133,33 121,44" fill="url(#bp-h)"></polygon><polygon points="121,55 134,68 108,68" fill="url(#bp-h)"></polygon>
  </svg>
  <div style="position: absolute; left: 15px; top: 13px; width: 78px; font: 600 14px/17px ${F.sans}">Konzert Stadthalle</div>
  <div style="position: absolute; left: 15px; right: 15px; bottom: 44px; font: 700 40px/40px ${F.sans}; letter-spacing: -0.04em">9 T</div>
  <div style="position: absolute; left: 15px; bottom: 14px">
    <svg aria-hidden="true" width="128" height="20" viewBox="0 0 128 20" style="display: block"><path d="M0 10H128M5 1V19M43 1V19M123 1V19" stroke="${t.ink}" stroke-width="1"></path><path d="M0 15L10 5M38 15L48 5M118 15L128 5" stroke="${t.ink}" stroke-width="2"></path><path d="M5 10H43" stroke="${t.accent}" stroke-width="4"></path></svg>
  </div>
</div>`;
export const widgetM = (t) => `
<div style="position: relative; width: 338px; height: 158px; box-sizing: border-box; padding: 15px 17px; border-radius: 24px; overflow: hidden; ${paper(t)} color: ${t.ink}">
  <div style="display: flex; justify-content: space-between; align-items: baseline"><span style="font: 600 15px/18px ${F.sans}">Konzert Stadthalle</span><span style="${M(500, '12px')}; color: ${t.ink2}">31.12., 20:00</span></div>
  <div style="display: flex; align-items: baseline; gap: 12px; margin-top: 8px"><span style="font: 700 46px/46px ${F.sans}; letter-spacing: -0.04em">9 T</span><span style="${M(600, '23px')}; color: ${t.accent}">10:35:42</span></div>
  <div style="position: relative; margin-top: 13px"><svg aria-hidden="true" width="304" height="34" viewBox="0 0 304 34" style="display: block"><path d="M0 10H304M5 1V20M96 1V20M299 1V20" stroke="${t.ink}" stroke-width="1"></path><path d="M0 15L10 5M91 15L101 5M294 15L304 5" stroke="${t.ink}" stroke-width="2"></path><path d="M5 10H96" stroke="${t.accent}" stroke-width="5"></path></svg><span style="position: absolute; left: 20px; top: 17px; ${M(500, '12px')}">noch da</span><span style="position: absolute; left: 156px; top: 17px; ${M(500, '12px')}; color: ${t.ink2}">verstrichen</span></div>
</div>`;

export const symbol = () => symbolBoard('Blaupause', 'blaupause', '#D6E2EC', T.light.ink, widgetS(T.light), widgetM(T.dark), F.sans);
