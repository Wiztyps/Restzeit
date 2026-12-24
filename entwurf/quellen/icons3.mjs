// Neue Entwürfe für das App-Symbol, zweite Runde: keine Buchstaben, neue Ideen (1024 × 1024).
import { F, board } from './lib.mjs';
import { THEMES, NAMES, IDS } from './themes.mjs';
import { sh, at } from './shade.mjs';
let uid = 0;
const lin = (id, stops, x1 = 0, y1 = 0, x2 = 0, y2 = 1) => `<linearGradient id="${id}" x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}">${stops.map(([o, c, a]) => `<stop offset="${o}" stop-color="${c}"${a !== undefined ? ` stop-opacity="${a}"` : ''}/>`).join('')}</linearGradient>`;
const linU = (id, stops, x1, y1, x2, y2) => `<linearGradient id="${id}" gradientUnits="userSpaceOnUse" x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}">${stops.map(([o, c, a]) => `<stop offset="${o}" stop-color="${c}"${a !== undefined ? ` stop-opacity="${a}"` : ''}/>`).join('')}</linearGradient>`;
const rad = (id, stops, cx = 0.5, cy = 0.5, r = 0.5) => `<radialGradient id="${id}" cx="${cx}" cy="${cy}" r="${r}">${stops.map(([o, c, a]) => `<stop offset="${o}" stop-color="${c}"${a !== undefined ? ` stop-opacity="${a}"` : ''}/>`).join('')}</radialGradient>`;
const blur = (id, s) => `<filter id="${id}" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="${s}"/></filter>`;

const PINK = { light: { main: '#D6246E', sand: '#FFC9DD' }, dark: { accent: '#FF7DB2' } };
const themeOf = (theme) => theme === 'hannahconda' ? PINK : THEMES[theme === 'hannahmarine' ? 'marine' : theme];
export function pal(theme, mode, clear = false) {
  const m = themeOf(theme).light.main, s = themeOf(theme).light.sand, grey = theme === 'graphit';
  if (mode === 'light') return {
    mode, top: sh(m, 0.075, 0.98), bot: sh(m, -0.055, 0.98), main: m, step: [sh(m, 0.13, 0.82), sh(m, 0.06, 0.92), sh(m, -0.01, 0.95), sh(m, -0.075, 0.85), sh(m, -0.14, 0.74)],
    deep: sh(m, -0.19, 0.66), fg: '#FFFFFF', fg2: at(m, 0.93, grey ? 1 : 0.22), fg3: at(m, 0.86, grey ? 1 : 0.42), faint: sh(m, 0.11, 0.85), sand: s, sandHi: sh(s, 0.05, 0.85), sandLo: sh(s, -0.09, 1.18, -8), shadow: sh(m, -0.24, 0.8)
  };
  if (mode === 'dark') { const a = themeOf(theme).dark.accent; const g = grey ? '#D8D9DC' : a; return {
    mode, clear, top: '#313133', bot: '#141415', main: g, step: [at(m, 0.36, 0.55), at(m, 0.31, 0.5), at(m, 0.26, 0.45), at(m, 0.215, 0.4), at(m, 0.17, 0.35)],
    deep: at(m, 0.16, 0.3), fg: sh(g, 0.05, 0.7), fg2: g, fg3: sh(g, -0.09), faint: at(m, 0.36, 0.55), sand: s, sandHi: sh(s, 0.04, 0.9), sandLo: sh(s, -0.09, 1.15, -8), shadow: '#000000'
  }; }
  return { mode, clear, top: '#242424', bot: '#0A0A0A', main: '#FFFFFF', step: ['#5A5A5A', '#474747', '#363636', '#272727', '#191919'], deep: '#101010', fg: '#FFFFFF', fg2: '#E2E2E2', fg3: '#BDBDBD', faint: '#4A4A4A', sand: '#C9C9C9', sandHi: '#DADADA', sandLo: '#A8A8A8', shadow: '#000000' };
}
const base = (c, id, extra = '') => `<defs>${lin(id + 'b', [[0, c.top], [1, c.bot]])}${extra}</defs>${c.clear ? '' : `<rect width="1024" height="1024" fill="url(#${id}b)"/>`}`;

export const DRAFTS = {
  treppe: { n: 'Treppe', d: (c, id) => {
    // Seitenansicht: Die Kugel ist schon eine Stufe unten und hat noch zwei vor sich.
    const X = [0, 232, 506, 780], Y = [322, 496, 670, 844], r = 24, R = 124, bx = 372;
    const stair = `M0 ${Y[0]}H${X[1] - r}A${r} ${r} 0 0 1 ${X[1]} ${Y[0] + r}V${Y[1]}H${X[2] - r}A${r} ${r} 0 0 1 ${X[2]} ${Y[1] + r}V${Y[2]}H${X[3] - r}A${r} ${r} 0 0 1 ${X[3]} ${Y[2] + r}V${Y[3]}H1024V1024H0Z`;
    return `${base(c, id, linU(id + 's', [[0, c.fg], [1, c.fg3]], 150, 330, 760, 1040) + rad(id + 'k', [[0, c.sandHi], [0.55, c.sand], [1, c.sandLo]], 0.35, 0.28, 0.82) + blur(id + 'f', 15) + `<clipPath id="${id}c"><path d="${stair}"/></clipPath>`)}
<path d="${stair}" fill="url(#${id}s)"/>
<g clip-path="url(#${id}c)">${X.slice(1).map((x, i) => `<rect x="${x}" y="0" width="${1024 - x}" height="1024" fill="${c.main}" opacity="${c.mode === 'light' ? 0.04 : 0}"/>`).join('')}<ellipse cx="${bx + 6}" cy="${Y[1] + 6}" rx="${R * 0.84}" ry="20" fill="${c.shadow}" opacity="0.45" filter="url(#${id}f)"/></g>
<circle cx="${bx}" cy="${Y[1] - R}" r="${R}" fill="url(#${id}k)"/>`;
  } },
  haken: { n: 'Häkchen-Uhr', d: (c, id) => {
    const px = 494, py = 584, R = 356, L = c.mode === 'light';
    const on = (w, r, x = 512, y = 512) => `${(x + r * Math.sin((w * Math.PI) / 180)).toFixed(1)} ${(y - r * Math.cos((w * Math.PI) / 180)).toFixed(1)}`;
    const tick = (w) => `<path d="M${on(w, R - 96)}L${on(w, R - 132)}" stroke="${L ? c.fg3 : c.faint}" stroke-width="24" stroke-linecap="round"/>`;
    return `${base(c, id, lin(id + 'd', [[0, L ? '#FFFFFF' : c.step[0]], [1, L ? c.fg2 : c.step[2]]]) + blur(id + 'f', 26))}
<circle cx="512" cy="542" r="${R}" fill="${c.shadow}" opacity="0.45" filter="url(#${id}f)"/>
<circle cx="512" cy="512" r="${R}" fill="url(#${id}d)"/>
<circle cx="512" cy="512" r="${R - 26}" fill="none" stroke="${L ? c.fg3 : c.faint}" stroke-width="52" opacity="${L ? 0.75 : 1}"/>
<path d="M${on(-58, R - 26)}A${R - 26} ${R - 26} 0 0 1 ${on(42, R - 26)}" fill="none" stroke="${c.sand}" stroke-width="52"/>
${[90, 180, 270].map(tick).join('')}
<path d="M${on(-53, 172, px, py)}L${px} ${py}L${on(40, 296, px, py)}" fill="none" stroke="${L ? c.main : c.fg}" stroke-width="88" stroke-linecap="round" stroke-linejoin="round"/>`;
  } },
  tiefe: { n: 'Tag für Tag', d: (c, id) => {
    const L = [[512, 512, 1024], [528, 528, 790], [544, 544, 570], [558, 558, 372]];
    const sq = ([x, y, s], f, ex = '') => `<rect x="${x - s / 2}" y="${y - s / 2}" width="${s}" height="${s}" rx="${s * 0.225}" fill="${f}" ${ex}/>`;
    return `<defs>${L.map((_, i) => lin(`${id}l${i}`, [[0, c.step[i]], [1, c.step[Math.min(4, i + 1)]]], 0, 0, 1, 1)).join('')}${rad(id + 'g', [[0, c.sand, 0.55], [1, c.sand, 0]])}${rad(id + 'k', [[0, c.sandHi], [1, c.sand]], 0.4, 0.35, 0.75)}${blur(id + 'f', 14)}
${L.slice(1).map(([x, y, s], i) => `<clipPath id="${id}c${i}"><rect x="${x - s / 2}" y="${y - s / 2}" width="${s}" height="${s}" rx="${s * 0.225}"/></clipPath>`).join('')}</defs>
${sq(L[0], `url(#${id}l0)`)}
${L.slice(1).map((q, i) => `${sq(q, `url(#${id}l${i + 1})`)}<g clip-path="url(#${id}c${i})"><path d="M${q[0] - q[2] / 2 - 80} ${q[1] - q[2] / 2 - 80}h${q[2] + 160}v${q[2] + 160}h-${q[2] + 160}ZM${q[0] - q[2] / 2 + 14} ${q[1] - q[2] / 2 + 18}m${q[2] * 0.225} 0h${q[2] * 0.55}a${q[2] * 0.225} ${q[2] * 0.225} 0 0 1 ${q[2] * 0.225} ${q[2] * 0.225}v${q[2] * 0.55}a${q[2] * 0.225} ${q[2] * 0.225} 0 0 1 -${q[2] * 0.225} ${q[2] * 0.225}h-${q[2] * 0.55}a${q[2] * 0.225} ${q[2] * 0.225} 0 0 1 -${q[2] * 0.225} -${q[2] * 0.225}v-${q[2] * 0.55}a${q[2] * 0.225} ${q[2] * 0.225} 0 0 1 ${q[2] * 0.225} -${q[2] * 0.225}Z" fill-rule="evenodd" fill="${c.shadow}" opacity="0.5" filter="url(#${id}f)"/></g>`).join('')}
<circle cx="570" cy="570" r="250" fill="url(#${id}g)"/>
<rect x="484" y="484" width="172" height="172" rx="52" fill="url(#${id}k)"/>`;
  } },
  sonne: { n: 'Abendsonne', d: (c, id) => {
    const h = 566, bars = [[640, 470, 1], [736, 330, 0.86], [832, 196, 0.7], [924, 84, 0.5]];
    return `<defs>${linU(id + 'h', [[0, c.mode === 'light' ? c.step[4] : c.top], [1, c.mode === 'light' ? c.step[0] : c.step[1]]], 0, 0, 0, h)}${linU(id + 'w', [[0, c.mode === 'light' ? c.step[3] : c.step[4]], [1, c.mode === 'light' ? c.deep : c.bot]], 0, h, 0, 1024)}${linU(id + 's', [[0, c.sandHi], [1, c.sandLo]], 0, h - 260, 0, h)}<clipPath id="${id}c"><rect width="1024" height="${h}"/></clipPath></defs>
<rect width="1024" height="${h + 1}" fill="url(#${id}h)"/><rect y="${h}" width="1024" height="${1024 - h}" fill="url(#${id}w)"/>
<g clip-path="url(#${id}c)"><circle cx="512" cy="${h - 4}" r="258" fill="url(#${id}s)"/></g>
${bars.map(([y, w, o]) => `<rect x="${512 - w / 2}" y="${y - 25}" width="${w}" height="50" rx="25" fill="${c.sand}" opacity="${o}"/>`).join('')}`;
  } },
  blatt: { n: 'Umblättern', d: (c, id) => {
    return `${base(c, id, linU(id + 'u', [[0, c.sandLo], [0.45, c.sand], [1, c.sandHi]], 690, 690, 1024, 1024) + linU(id + 'k', [[0, c.fg], [0.55, c.fg2], [1, c.fg3]], 560, 560, 760, 760) + blur(id + 'f', 30))}
<path d="M1024 330C1000 420 860 640 640 860C540 960 440 1010 330 1024H1024Z" fill="url(#${id}u)"/>
<path d="M1024 330C900 480 700 520 520 500C470 496 440 530 446 580C470 760 470 900 330 1024C440 1010 560 950 720 790C880 630 1000 440 1024 330Z" fill="${c.shadow}" opacity="0.5" filter="url(#${id}f)"/>
<path d="M1024 330C900 460 720 490 560 474C500 468 468 500 474 560C490 720 460 900 330 1024C470 990 610 910 760 760C910 610 990 470 1024 330Z" fill="url(#${id}k)"/>`;
  } },
  zeiger: { n: 'Zeiger', d: (c, id) => {
    // Das Symbol selbst ist das Zifferblatt: Restfläche hell, Zeiger in der Zweitfarbe.
    const cx = 512, cy = 512, R = 900, a1 = 128, n = 64;
    const pt = (w, r = R) => `${(cx + r * Math.sin((w * Math.PI) / 180)).toFixed(1)} ${(cy - r * Math.cos((w * Math.PI) / 180)).toFixed(1)}`;
    const hand = (w, l, wd, col) => `<path d="M${cx} ${cy}L${pt(w, l)}" stroke="${col}" stroke-width="${wd}" stroke-linecap="round"/>`;
    return `<defs>${lin(id + 'b', [[0, c.step[3]], [1, c.step[4]]])}${linU(id + 'r', [[0, c.step[0]], [1, c.step[1]]], 512, 0, 900, 1024)}${blur(id + 'f', 22)}</defs>
<rect width="1024" height="1024" fill="url(#${id}b)"/>
<path d="M${cx} ${cy}L${pt(0)}L${pt(64)}L${pt(a1)}Z" fill="url(#${id}r)"/>
<g transform="translate(-10 22)" opacity="0.4" filter="url(#${id}f)">${hand(a1, 330, 92, c.shadow)}</g>
${hand(a1, 330, 92, c.sand)}
<circle cx="${cx}" cy="${cy}" r="92" fill="${c.fg}"/><circle cx="${cx}" cy="${cy}" r="34" fill="${c.step[3]}"/>`;
  } },
  spirale: { n: 'Spirale', d: (c, id) => {
    const w = 92, r = 120;
    return `${base(c, id)}
<path d="M196 706V${196 + r}A${r} ${r} 0 0 1 ${196 + r} 196H${828 - r}A${r} ${r} 0 0 1 828 ${196 + r}V470" fill="none" stroke="${c.faint}" stroke-width="${w}" stroke-linecap="round"/>
<path d="M828 470V${828 - r}A${r} ${r} 0 0 1 ${828 - r} 828H${346 + 100}A100 100 0 0 1 346 728V${346 + 90}A90 90 0 0 1 436 346H${678 - 90}A90 90 0 0 1 678 436V${678 - 80}A80 80 0 0 1 598 678H512" fill="none" stroke="${c.fg}" stroke-width="${w}" stroke-linecap="round"/>
<circle cx="512" cy="512" r="70" fill="${c.sand}"/>`;
  } },
  paar: { n: 'Kreis und Kachel', d: (c, id) => {
    return `${base(c, id, linU(id + 'q', [[0, c.fg], [1, c.fg2]], 210, 210, 640, 640) + linU(id + 'k', [[0, c.sandHi], [1, c.sandLo]], 420, 420, 820, 830) + blur(id + 'f', 30) + `<clipPath id="${id}c"><rect x="206" y="206" width="432" height="432" rx="104"/></clipPath>`)}
<rect x="206" y="206" width="432" height="432" rx="104" fill="url(#${id}q)"/>
<g clip-path="url(#${id}c)"><circle cx="596" cy="616" r="236" fill="${c.shadow}" opacity="0.5" filter="url(#${id}f)"/></g>
<circle cx="596" cy="596" r="232" fill="url(#${id}k)"/>`;
  } },
  pendel: { n: 'Pendel', d: (c, id) => {
    const L = 610, cx = 512, cy = 118, pos = (w) => [cx + L * Math.sin((w * Math.PI) / 180), cy + L * Math.cos((w * Math.PI) / 180)];
    const g = [[-27, 0.16], [-11, 0.3], [6, 0.5]], e = pos(25);
    return `${base(c, id, rad(id + 'k', [[0, c.sandHi], [0.6, c.sand], [1, c.sandLo]], 0.36, 0.3, 0.8))}
${g.map(([w, o]) => { const p = pos(w); return `<circle cx="${p[0]}" cy="${p[1]}" r="120" fill="${c.fg}" opacity="${o * 0.6}"/>`; }).join('')}
<path d="M${cx} ${cy}L${e[0]} ${e[1]}" stroke="${c.fg}" stroke-width="30" stroke-linecap="round"/><circle cx="${cx}" cy="${cy}" r="40" fill="${c.fg}"/>
<circle cx="${e[0]}" cy="${e[1]}" r="132" fill="url(#${id}k)"/>`;
  } },
  korn: { n: 'Das letzte Korn', d: (c, id) => {
    return `${base(c, id, linU(id + 'd', [[0, c.sandHi], [1, c.sandLo]], 512, 640, 720, 1024) + rad(id + 'k', [[0, c.sandHi], [0.6, c.sand], [1, c.sandLo]], 0.36, 0.3, 0.8))}
<path d="M-80 1100V836C170 836 450 634 724 634C880 634 990 700 1104 724V1100Z" fill="${c.faint}" opacity="${c.mode === 'light' ? 0.6 : 0.75}"/>
<path d="M0 1024V880C230 880 350 668 512 668C674 668 794 880 1024 880V1024Z" fill="url(#${id}d)"/>
<circle cx="512" cy="112" r="34" fill="${c.sand}" opacity="0.45"/><circle cx="512" cy="232" r="56" fill="${c.sand}" opacity="0.72"/><circle cx="512" cy="430" r="98" fill="url(#${id}k)"/>`;
  } }
};
/** Spielmodus: Die Schlange kriecht die Treppe hinunter. */
export function hannah(mode, id = `h${uid++}`, clear = false, tone = 'pink') {
  const dk = mode === 'dark', ti = mode === 'tinted';
  const k = ti ? { a: '#242424', b: '#0A0A0A', s1: '#8E8E8E', s2: '#5E5E5E', body: '#FFFFFF', spot: '#6A6A6A', eye: '#0A0A0A', white: '#FFFFFF', tongue: '#C9C9C9' }
    : dk ? { a: '#4A1A3A', b: '#210817', s1: '#8C3A66', s2: '#5A1D42', body: '#FF7DB2', spot: '#FFE1EC', eye: '#2A0718', white: '#FFFFFF', tongue: '#FFD3E4' }
    : { a: '#FFA3C6', b: '#F277A8', s1: '#FFFFFF', s2: '#FFD0E1', body: '#D6246E', spot: '#FFE1EC', eye: '#3B0F27', white: '#FFFFFF', tongue: '#8C0F47' };
  // Dieselbe Zeichnung in Marine, für alle, denen Pink zu viel ist
  if (tone === 'marine' && !ti) Object.assign(k, dk ? { a: '#1D2E49', b: '#0A111C', s1: '#3D5E91', s2: '#223C63', body: '#8FB8F0', spot: '#FA987A', eye: '#0F1B2D', tongue: '#FBC3AF' }
    : { a: '#BCD2F0', b: '#8DB0DF', s1: '#FFFFFF', s2: '#D3E1F5', body: '#1C4172', spot: '#FA987A', eye: '#0F1B2D', tongue: '#B4341F' });
  const X = [0, 232, 506, 780], Y = [322, 496, 670, 844], r = 24, w = 104, h = w / 2, q = 62;
  const stair = `M0 ${Y[0]}H${X[1] - r}A${r} ${r} 0 0 1 ${X[1]} ${Y[0] + r}V${Y[1]}H${X[2] - r}A${r} ${r} 0 0 1 ${X[2]} ${Y[1] + r}V${Y[2]}H${X[3] - r}A${r} ${r} 0 0 1 ${X[3]} ${Y[2] + r}V${Y[3]}H1024V1024H0Z`;
  const x1 = X[1] + h, x2 = X[2] + h, y0 = Y[0] - h, y1 = Y[1] - h, y2 = Y[2] - h, hx = 706;
  const spots = [[70, y0], [190, y0], [x1, (y0 + y1) / 2 + 6], [x1 + 108, y1], [x1 + 212, y1], [x2, (y1 + y2) / 2 + 2]];
  return `<defs>${lin(id + 'b', [[0, k.a], [1, k.b]])}${linU(id + 's', [[0, k.s1], [1, k.s2]], 150, 330, 760, 1040)}</defs>${clear ? '' : `<rect width="1024" height="1024" fill="url(#${id}b)"/>`}
<path d="${stair}" fill="url(#${id}s)"/>
<path d="M-80 ${y0}H${x1 - q}A${q} ${q} 0 0 1 ${x1} ${y0 + q}V${y1 - q + 8}A${q - 8} ${q - 8} 0 0 0 ${x1 + q - 8} ${y1}H${x2 - q}A${q} ${q} 0 0 1 ${x2} ${y1 + q}V${y2 - q + 8}A${q - 8} ${q - 8} 0 0 0 ${x2 + q - 8} ${y2}H${hx}" fill="none" stroke="${k.body}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>
${spots.map(([x, y]) => `<rect x="${x - 17}" y="${y - 17}" width="34" height="34" transform="rotate(45 ${x} ${y})" fill="${k.spot}"/>`).join('')}
<path d="M${hx + 80} ${y2 + 2}h52l28 -20m-28 20l28 20" fill="none" stroke="${k.tongue}" stroke-width="15" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M${hx - 60} ${y2 - 52}C${hx - 20} ${y2 - 92} ${hx + 118} ${y2 - 84} ${hx + 118} ${y2 - 4}C${hx + 118} ${y2 + 44} ${hx + 70} ${y2 + 52} ${hx + 20} ${y2 + 52}H${hx - 60}Z" fill="${k.body}"/>
<circle cx="${hx + 34}" cy="${y2 - 34}" r="25" fill="${k.white}"/><circle cx="${hx + 41}" cy="${y2 - 31}" r="13" fill="${k.eye}"/>
<path d="M${hx + 32} ${y2 + 22}Q${hx + 66} ${y2 + 26} ${hx + 90} ${y2 + 10}" fill="none" stroke="${k.white}" stroke-width="8" stroke-linecap="round" opacity="${ti ? 0 : 0.9}"/>`;
}
export const svg = (k, theme, mode, size, set = DRAFTS) => { const id = `i${uid++}`; return `<svg aria-hidden="true" width="${size}" height="${size}" viewBox="0 0 1024 1024" style="display: block">${set[k].d(pal(theme, mode), id)}</svg>`; };

// --- Tafeln -------------------------------------------------------------------------------------------------
export const PICKS = [
  ['treppe', 'Treppe', 'Countdown heißt herunterzählen. Die Kugel hat noch zwei Stufen vor sich, dann ist der Termin da.'],
  ['haken', 'Uhr', 'Die Zeiger bilden ein Häkchen. Der farbige Bogen am Rand ist die Zeit, die noch bleibt.']
];
const S = (w, s, l, x = '') => `font: ${w} ${s}px/${l}px ${F.sans}; ${x}`;
const wrap = (inner, size) => `<span style="display: block; width: ${size}px; height: ${size}px; border-radius: ${(size * 0.2237).toFixed(1)}px; overflow: hidden; flex: none">${inner}</span>`;
export const app = (k, th, m, size) => wrap(k === 'hannah' ? `<svg aria-hidden="true" width="${size}" height="${size}" viewBox="0 0 1024 1024" style="display: block">${hannah(m, undefined, false, th === 'hannahmarine' ? 'marine' : 'pink')}</svg>` : svg(k, th, m, size), size);
export function einzeln(i) {
  const [k, n, text] = PICKS[i], t = THEMES.marine.light;
  const cap = (x) => `<span style="${S(500, 12.5, 16)}; color: ${t.ink2}">${x}</span>`;
  const cell = (inner, label) => `<span style="display: flex; flex-direction: column; align-items: center; gap: 7px">${inner}${cap(label)}</span>`;
  return board({ title: n, root: `background: ${t.page}; color: ${t.ink}; padding: 34px 32px 0; font-family: ${F.sans}`, body: `
<div style="display: grid; place-items: center">${app(k, 'marine', 'light', 262)}</div>
<h1 style="margin: 26px 0 0; ${S(720, 25, 30)}; letter-spacing: -0.02em">${n}</h1>
<p style="margin: 6px 0 0; ${S(450, 15.5, 22)}; color: ${t.ink2}; min-height: 66px">${text}</p>
<div style="margin-top: 16px; padding: 18px 20px 14px; border-radius: 16px; background: ${t.card}; display: flex; justify-content: space-between; align-items: flex-end">${cell(app(k, 'marine', 'dark', 72), 'Dunkel')}${cell(app(k, 'marine', 'tinted', 72), 'Getönt')}${cell(app(k, 'marine', 'light', 60), 'Startseite')}${cell(app(k, 'marine', 'light', 29), 'Klein')}</div>
<div style="margin-top: 12px; padding: 18px 20px 14px; border-radius: 16px; background: ${t.card}; display: grid; grid-template-columns: repeat(3, 1fr); gap: 14px 0; justify-items: center">${IDS.slice(1).map((x) => cell(app(k, x, 'light', 52), NAMES[x])).join('')}</div>` });
}
export function vergleich() {
  const t = THEMES.marine.light, set = [['treppe', 'Treppe'], ['haken', 'Uhr'], ['hannah', 'Schlange']];
  const grid = (m, back, ink) => `<div style="border-radius: 28px; padding: 24px 12px 18px; background: ${back}; display: grid; grid-template-columns: repeat(3, 1fr); justify-items: center">${set.map(([k, n]) => `<span style="display: flex; flex-direction: column; align-items: center; gap: 9px"><span>${app(k, 'marine', m, 82)}</span><span style="${S(550, 13, 16)}; color: ${ink}">${n}</span></span>`).join('')}</div>`;
  return board({ title: 'Drei App-Symbole zur Wahl', root: `background: ${t.page}; color: ${t.ink}; padding: 30px 20px 0; font-family: ${F.sans}`, body: `
<h1 style="margin: 0 6px; ${S(720, 25, 30)}; letter-spacing: -0.02em">Drei zur Wahl</h1>
<p style="margin: 4px 6px 18px; ${S(450, 15, 21)}; color: ${t.ink2}">Die Treppe ist Standard. Treppe und Uhr nehmen auf Wunsch die Farben deines Farbthemas an.</p>
${grid('light', '#BFD3E6', '#14202B')}
<div style="height: 14px"></div>
${grid('dark', '#0E141B', '#FFFFFF')}
<div style="height: 14px"></div>
${grid('tinted', '#26313B', '#FFFFFF')}` });
}
export function spielmodus() {
  const t = THEMES.marine.light;
  const cap = (x) => `<span style="${S(500, 12.5, 16)}; color: #87445F">${x}</span>`;
  const cell = (inner, label) => `<span style="display: flex; flex-direction: column; align-items: center; gap: 7px">${inner}${cap(label)}</span>`;
  return board({ title: 'Schlange', root: `background: #FFE9F1; color: #3B0F27; padding: 34px 32px 0; font-family: ${F.sans}`, body: `
<div style="display: grid; place-items: center">${app('hannah', '', 'light', 262)}</div>
<h1 style="margin: 26px 0 0; ${S(720, 25, 30)}; letter-spacing: -0.02em">Schlange</h1>
<p style="margin: 6px 0 0; ${S(450, 15.5, 22)}; color: #87445F">Statt der Kugel kriecht die Schlange die Treppe hinunter. Sie kommt von selbst, sobald du Hannahconda Beta einschaltest.</p>
${['', 'hannahmarine'].map((th, i) => `<div style="margin-top: ${i ? 12 : 22}px; padding: 18px 20px 14px; border-radius: 16px; background: #FFFFFF; display: flex; justify-content: space-between; align-items: flex-end">${cell(app('hannah', th, i ? 'light' : 'dark', 72), i ? 'In Marine' : 'Dunkel')}${cell(app('hannah', th, i ? 'dark' : 'tinted', 72), i ? 'Dunkel' : 'Getönt')}${cell(app('hannah', th, 'light', 60), 'Startseite')}${cell(app('hannah', th, 'light', 29), 'Klein')}</div>`).join('')}` });
}

/** Fertige SVG-Datei für den Export. Dunkel und getönt ohne Hintergrund, den stellt iOS. */
export const file = (k, theme, mode) => {
  const clear = mode !== 'light', id = 'x';
  const c = pal(theme, mode, clear);
  // Auf dem blassen Rand der pinken Uhr braucht der Bogen eine kräftigere Farbe.
  if (k === 'uhr' && theme === 'hannahconda' && mode === 'light') c.sand = '#F06A9F';
  const inner = k === 'schlange' ? hannah(mode, id, clear, theme === 'hannahmarine' ? 'marine' : 'pink') : DRAFTS[k === 'uhr' ? 'haken' : k].d(c, id);
  return `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">${inner}</svg>`;
};
