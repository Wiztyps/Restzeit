// Fünf neue Entwürfe für das App-Symbol (1024 × 1024). mode: light | dark | tinted
import { F, board } from './lib.mjs';
import { THEMES, NAMES, IDS } from './themes.mjs';
import { icon as current } from './std.mjs';
const pal = (t, mode) => mode === 'light' ? { bg: t.light.main, dim: t.light.main2, fg: '#FFFFFF', sand: t.light.sand, deep: t.light.main }
  : mode === 'dark' ? { bg: null, dim: t.dark.soft, fg: t.dark.accent, sand: t.dark.sand, deep: '#1B1B1D' }
  : { bg: '#000000', dim: '#3A3A3A', fg: '#FFFFFF', sand: '#B4B4B4', deep: '#000000' };
const bg = (c) => c.bg ? `<rect width="1024" height="1024" fill="${c.bg}"/>` : '';
let uid = 0;
export const DESIGNS = {
  A: { n: 'Randlose Sanduhr', s: 'Die Sanduhr füllt das ganze Symbol. Zwei große Bögen formen das Glas, nichts lenkt ab.', d: (t, m) => {
    const c = pal(t, m), id = `gl${uid++}`, r = 474, cx = 512 - 34 - r, line = 40;
    const x = (y, k = r) => cx + Math.sqrt(k * k - (y - 512) ** 2); // rechte Kante des linken Kreises
    const pad = r + line / 2 + 16, topY = 262, L = x(topY, pad), glass = m === 'light' ? t.light.main2 : c.dim;
    return `<defs><clipPath id="${id}"><path d="M${cx} ${512 - pad}A${pad} ${pad} 0 0 1 ${cx} ${512 + pad}L-900 1500H1924L${1024 - cx} ${512 + pad}A${pad} ${pad} 0 0 1 ${1024 - cx} ${512 - pad}L1924 -500H-900Z"/></clipPath></defs>
${c.bg ? `<rect width="1024" height="1024" fill="${c.bg}"/>` : ''}
<path d="M-200 -200H1224V1224H-200Z M${cx} ${512 - r}A${r} ${r} 0 0 1 ${cx} ${512 + r}A${r} ${r} 0 0 1 ${cx} ${512 - r}Z M${1024 - cx} ${512 - r}A${r} ${r} 0 0 0 ${1024 - cx} ${512 + r}A${r} ${r} 0 0 0 ${1024 - cx} ${512 - r}Z" fill-rule="evenodd" fill="${glass}"/>
<g clip-path="url(#${id})"><path d="M0 ${topY}H1024V512H0Z" fill="${c.sand}"/><rect x="502" y="500" width="20" height="300" fill="${c.sand}"/><path d="M-60 1100V930C230 930 380 742 512 742C644 742 794 930 1084 930V1100Z" fill="${c.sand}"/></g>
<circle cx="${cx}" cy="512" r="${r}" fill="none" stroke="${c.fg}" stroke-width="${line}"/><circle cx="${1024 - cx}" cy="512" r="${r}" fill="none" stroke="${c.fg}" stroke-width="${line}"/>`;
  } },
  B: { n: 'R mit Zeiger', s: 'Ein R wie Restzeit. Der Bogen ist das Zifferblatt, das Bein der Uhrzeiger.', d: (t, m) => {
    const c = pal(t, m);
    return `${bg(c)}<rect x="284" y="224" width="104" height="576" rx="30" fill="${c.fg}"/>
<path d="M340 224H546A204 204 0 0 1 546 632H340ZM546 328A100 100 0 0 0 546 528A100 100 0 0 0 546 328Z" fill-rule="evenodd" fill="${c.fg}"/>
<path d="M546 428L716 748" stroke="${c.bg ?? '#1F1F21'}" stroke-width="164" stroke-linecap="round"/>
<path d="M546 428L716 748" stroke="${c.sand}" stroke-width="104" stroke-linecap="round"/>`;
  } },
  C: { n: 'Tagesraster', s: 'Sechzehn Tage auf einen Blick: vergangene blass, heute farbig, der Rest weiß.', d: (t, m) => {
    const c = pal(t, m), s = 138, g = 52, o = (1024 - 4 * s - 3 * g) / 2;
    return `${bg(c)}${Array.from({ length: 16 }, (_, i) => `<rect x="${o + (i % 4) * (s + g)}" y="${o + Math.floor(i / 4) * (s + g)}" width="${s}" height="${s}" rx="36" fill="${i < 9 ? c.dim : i === 9 ? c.sand : c.fg}"/>`).join('')}`;
  } },
  D: { n: 'Balkenplan', s: 'Drei Einträge mit ihrer Restzeit, wie im Bauzeitenplan. Der kürzeste Balken ist als Nächstes dran.', d: (t, m) => {
    const c = pal(t, m), x = 208, w = 608, h = 132, g = 68, y = (1024 - 3 * h - 2 * g) / 2;
    return `${bg(c)}${[[0.82, c.fg], [0.54, c.fg], [0.26, c.sand]].map(([p, f], i) => `<rect x="${x}" y="${y + i * (h + g)}" width="${w}" height="${h}" rx="38" fill="${c.dim}"/><rect x="${x}" y="${y + i * (h + g)}" width="${(w * p).toFixed(0)}" height="${h}" rx="38" fill="${f}"/>`).join('')}`;
  } },
  E: { n: 'Kerzenuhr', s: 'Früher las man die Zeit an der Kerze ab. Was blass ist, ist schon heruntergebrannt.', d: (t, m) => {
    const c = pal(t, m), x = 382, w = 260, top = 494, bottom = 812;
    return `${bg(c)}<g transform="translate(512 512) scale(1.12) translate(-512 -516)"><rect x="${x}" y="222" width="${w}" height="${bottom - 222}" rx="44" fill="${c.dim}"/>
<path d="M${x} ${top + 20}C${x + 60} ${top - 14} ${x + w - 60} ${top - 14} ${x + w} ${top + 20}V${bottom - 44}A44 44 0 0 1 ${x + w - 44} ${bottom}H${x + 44}A44 44 0 0 1 ${x} ${bottom - 44}Z" fill="${c.fg}"/>
<path d="M512 ${top - 6}V430" stroke="${c.fg}" stroke-width="20" stroke-linecap="round"/>
<path d="M512 236C512 236 592 326 592 392A80 80 0 0 1 432 392C432 326 512 236 512 236Z" fill="${c.sand}"/>
${[590, 666, 742].map((q, i) => `<rect x="${x + w - (i === 1 ? 118 : 82)}" y="${q - 9}" width="${i === 1 ? 118 : 82}" height="18" fill="${c.deep}"/>`).join('')}</g>`;
  } }
};
const S = (w, s, l, x = '') => `font: ${w} ${s}px/${l}px ${F.sans}; ${x}`;
const svg = (k, th, m, size) => `<svg aria-hidden="true" width="${size}" height="${size}" viewBox="0 0 1024 1024" style="display: block">${k === '0' ? current(THEMES[th][m === 'dark' ? 'dark' : 'light'], m) : DESIGNS[k].d(THEMES[th], m)}</svg>`;
export const app = (k, th, m, size) => `<span style="display: block; width: ${size}px; height: ${size}px; border-radius: ${(size * 0.2237).toFixed(1)}px; overflow: hidden; flex: none; ${m === 'dark' ? 'background: linear-gradient(#313133, #141415)' : ''}">${svg(k, th, m, size)}</span>`;
export function einzeln(k) {
  const t = THEMES.indigo.light, q = DESIGNS[k];
  const cap = (x) => `<span style="${S(500, 12.5, 16)}; color: ${t.ink2}">${x}</span>`;
  const cell = (inner, label) => `<span style="display: flex; flex-direction: column; align-items: center; gap: 7px">${inner}${cap(label)}</span>`;
  return board({ title: `${k}  ${q.n}`, root: `background: ${t.page}; color: ${t.ink}; padding: 34px 32px 0; font-family: ${F.sans}`, body: `
<div style="display: grid; place-items: center">${app(k, 'indigo', 'light', 262)}</div>
<h1 style="margin: 26px 0 0; ${S(720, 25, 30)}; letter-spacing: -0.02em">${k}  ${q.n}</h1>
<p style="margin: 6px 0 0; ${S(450, 15.5, 22)}; color: ${t.ink2}">${q.s}</p>
<div style="margin-top: 22px; padding: 18px 20px 14px; border-radius: 16px; background: ${t.card}; display: flex; justify-content: space-between; align-items: flex-end">${cell(app(k, 'indigo', 'dark', 72), 'Dunkel')}${cell(app(k, 'indigo', 'tinted', 72), 'Getönt')}${cell(app(k, 'indigo', 'light', 60), 'Startseite')}${cell(app(k, 'indigo', 'light', 29), 'Klein')}</div>
<div style="margin-top: 12px; padding: 18px 20px 14px; border-radius: 16px; background: ${t.card}; display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px 0; justify-items: center">${IDS.slice(1).map((x) => cell(app(k, x, 'light', 52), NAMES[x])).join('')}</div>` });
}
export function vergleich() {
  const names = [['0', 'Bisher, geglättet'], ['A', 'A  Randlos'], ['B', 'B  R mit Zeiger'], ['C', 'C  Tagesraster'], ['D', 'D  Balkenplan'], ['E', 'E  Kerzenuhr']];
  const grid = (m, back, ink) => `<div style="border-radius: 28px; padding: 24px 14px 18px; background: ${back}"><div style="display: grid; grid-template-columns: repeat(3, 1fr); gap: 22px 0; justify-items: center">${names.map(([k, n]) => `<span style="display: flex; flex-direction: column; align-items: center; gap: 7px; width: 104px"><span>${app(k, 'indigo', m, 64)}</span><span style="${S(550, 12, 15)}; color: ${ink}; text-align: center">${n}</span></span>`).join('')}</div></div>`;
  const t = THEMES.indigo.light;
  return board({ title: 'Alle im Vergleich', root: `background: ${t.page}; color: ${t.ink}; padding: 30px 20px 0; font-family: ${F.sans}`, body: `
<h1 style="margin: 0 6px; ${S(720, 25, 30)}; letter-spacing: -0.02em">In echter Größe</h1>
<p style="margin: 4px 6px 16px; ${S(450, 15, 21)}; color: ${t.ink2}">So groß erscheinen sie auf dem Startbildschirm.</p>
${grid('light', '#BFD3E6', '#14202B')}
<div style="height: 14px"></div>
${grid('dark', '#0E141B', '#FFFFFF')}
<div style="margin-top: 14px; border-radius: 28px; padding: 18px 14px 16px; background: #26313B; display: grid; grid-template-columns: repeat(6, 1fr); justify-items: center">${names.map(([k]) => app(k, 'indigo', 'tinted', 44)).join('')}</div>` });
}
