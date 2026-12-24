// App-Symbole (1024 × 1024). mode: light | dark | tinted
// dunkel: durchsichtiger Grund (iOS legt seinen eigenen dunklen Verlauf darunter); getönt: Graustufen.
const range = (n) => Array.from({ length: n }, (_, i) => i);

export function kante(mode) {
  const c = {
    light: { bg: '#4337D2', facet: '#392DC0', frame: '#FFFFFF', glass: '#5A4FE4', sand: '#F6BE4B' },
    dark: { bg: null, facet: null, frame: '#A79FFF', glass: '#2A2558', sand: '#FFC75A' },
    tinted: { bg: '#000000', facet: null, frame: '#FFFFFF', glass: '#3A3A3A', sand: '#B9B9B9' }
  }[mode];
  return `
${c.bg ? `<rect width="1024" height="1024" fill="${c.bg}"/>` : ''}
${c.facet ? `<polygon points="0,1024 1024,0 1024,1024" fill="${c.facet}"/>` : ''}
<polygon points="318,300 706,300 706,404 546,512 706,620 706,724 318,724 318,620 478,512 318,404" fill="${c.glass}"/>
<path d="M318 300V404L478 512L318 620V724M706 300V404L546 512L706 620V724" fill="none" stroke="${c.frame}" stroke-width="46" stroke-linejoin="miter"/>
<polygon points="228,226 760,226 796,262 796,312 264,312 228,276" fill="${c.frame}"/>
<polygon points="228,712 760,712 796,748 796,798 264,798 228,762" fill="${c.frame}"/>
<polygon points="412,424 612,424 512,494" fill="${c.sand}"/>
<rect x="500" y="520" width="24" height="24" fill="${c.sand}"/>
<rect x="500" y="564" width="24" height="24" fill="${c.sand}"/>
<rect x="500" y="608" width="24" height="24" fill="${c.sand}"/>
<polygon points="512,644 668,706 668,712 356,712 356,706" fill="${c.sand}"/>`;
}

export function blaupause(mode) {
  const c = {
    light: { bg: '#0C3F74', grid: '#1D568F', line: '#FFFFFF', aid: '#86BDEB' },
    dark: { bg: null, grid: '#16395C', line: '#A9D8FF', aid: '#5E9BCB' },
    tinted: { bg: '#000000', grid: '#2A2A2A', line: '#FFFFFF', aid: '#9A9A9A' }
  }[mode];
  const id = `h-${mode}`;
  const hatch = range(34).map((i) => `<path d="M${-420 + i * 40} 800L${180 + i * 40} 200" stroke="${c.line}" stroke-width="13"/>`).join('');
  return `
<defs><clipPath id="${id}"><polygon points="392,392 632,392 512,492"/><polygon points="512,592 700,742 324,742"/></clipPath></defs>
${c.bg ? `<rect width="1024" height="1024" fill="${c.bg}"/>` : ''}
${range(7).map((i) => `<path d="M${128 * (i + 1)} 0V1024M0 ${128 * (i + 1)}H1024" stroke="${c.grid}" stroke-width="5"/>`).join('')}
<path d="M512 132V826" stroke="${c.aid}" stroke-width="9" stroke-dasharray="78 22 12 22" fill="none"/>
<g clip-path="url(#${id})">${hatch}</g>
<path d="M252 236H772V312L546 492L772 672V748H252V672L478 492L252 312Z" fill="none" stroke="${c.line}" stroke-width="32" stroke-linejoin="miter"/>
<path d="M252 790V900M772 790V900M214 864H810" stroke="${c.aid}" stroke-width="13" fill="none"/>
<path d="M222 894L282 834M742 894L802 834" stroke="${c.line}" stroke-width="22" fill="none"/>`;
}

export function messwerk(mode) {
  const c = {
    light: { bg: '#1B1E1C', off: '#565C57', on: '#FF6A1F', top: '#ECEEE8', bottom: '#FF6A1F' },
    dark: { bg: null, off: '#4A504B', on: '#FF7A33', top: '#ECEEE8', bottom: '#FF7A33' },
    tinted: { bg: '#000000', off: '#4A4A4A', on: '#FFFFFF', top: '#FFFFFF', bottom: '#A9A9A9' }
  }[mode];
  const ticks = range(60).map((i) => {
    const a = (i * 6 * Math.PI) / 180, big = i % 5 === 0;
    const r1 = big ? 356 : 380, r2 = 420;
    const p = (r) => [512 + r * Math.sin(a), 512 - r * Math.cos(a)].map((v) => v.toFixed(1)).join(' ');
    return `<path d="M${p(r1)}L${p(r2)}" stroke="${i <= 40 ? c.on : c.off}" stroke-width="${big ? 22 : 11}"/>`;
  }).join('');
  return `
${c.bg ? `<rect width="1024" height="1024" fill="${c.bg}"/>` : ''}
${ticks}
<polygon points="318,300 706,300 512,498" fill="${c.top}"/>
<polygon points="512,526 706,724 318,724" fill="${c.bottom}"/>`;
}

export function abfahrt(mode) {
  const c = {
    light: { bg: '#0D0F13', up: '#262B34', lo: '#1B1F27', hinge: '#4B5360', y: '#FFD21F', cut: '#262B34' },
    dark: { bg: null, up: '#262B34', lo: '#1B1F27', hinge: '#5A6371', y: '#FFD84A', cut: '#262B34' },
    tinted: { bg: '#000000', up: '#333333', lo: '#262626', hinge: '#6A6A6A', y: '#FFFFFF', cut: '#333333' }
  }[mode];
  return `
${c.bg ? `<rect width="1024" height="1024" fill="${c.bg}"/>` : ''}
<rect x="136" y="116" width="752" height="388" fill="${c.up}"/>
<rect x="136" y="520" width="752" height="388" fill="${c.lo}"/>
<polygon points="268,220 756,220 756,300 566,504 458,504 268,300" fill="${c.y}"/>
<polygon points="352,284 672,284 672,300 600,378 424,378 352,300" fill="${c.cut}"/>
<polygon points="458,520 566,520 756,724 756,804 268,804 268,724" fill="${c.y}"/>
<rect x="116" y="464" width="40" height="96" fill="${c.hinge}"/>
<rect x="868" y="464" width="40" height="96" fill="${c.hinge}"/>`;
}

export function raster(mode) {
  const c = {
    light: { bg: '#FFFFFF', gone: '#D2D2D2', full: '#0B0B0B', now: '#E11200' },
    dark: { bg: null, gone: '#4A4A4A', full: '#F4F4F4', now: '#FF4B3E' },
    tinted: { bg: '#000000', gone: '#4A4A4A', full: '#FFFFFF', now: '#9C9C9C' }
  }[mode];
  const s = 88, g = 20, o = (1024 - 7 * s - 6 * g) / 2;
  const rows = [[7, 'gone'], [5, 'gone'], [3, 'full'], [1, 'now'], [3, 'full'], [5, 'full'], [7, 'full']];
  const sq = rows.map(([n, k], r) => range(n).map((i) => {
    const col = (7 - n) / 2 + i;
    return `<rect x="${o + col * (s + g)}" y="${o + r * (s + g)}" width="${s}" height="${s}" fill="${c[k]}"/>`;
  }).join('')).join('');
  return `${c.bg ? `<rect width="1024" height="1024" fill="${c.bg}"/>` : ''}${sq}`;
}

export function arbeit(mode) {
  const c = {
    light: { bg: '#1F3038', a: '#FFFFFF', b: '#7EC3CF' },
    dark: { bg: null, a: '#E9EEF1', b: '#7EC3CF' },
    tinted: { bg: '#000000', a: '#FFFFFF', b: '#9A9A9A' }
  }[mode];
  return `
${c.bg ? `<rect width="1024" height="1024" fill="${c.bg}"/>` : ''}
<path d="M272 260H752M272 764H752" stroke="${c.a}" stroke-width="44"/>
<path d="M332 260V356L692 668V764M692 260V356L332 668V764" fill="none" stroke="${c.a}" stroke-width="44" stroke-linejoin="miter"/>
<polygon points="512,596 610,682 610,714 414,714 414,682" fill="${c.b}"/>`;
}

export function hannahconda(mode) {
  const c = {
    light: { bg: '#FFD3E4', back: '#C2185B', body: '#F0418C', spot: '#FFFFFF', dark: '#4A0E2E', tongue: '#4A0E2E' },
    dark: { bg: null, back: '#A3185A', body: '#FF5FA2', spot: '#FFE3EF', dark: '#2A0718', tongue: '#FFE3EF' },
    tinted: { bg: '#000000', back: '#6A6A6A', body: '#FFFFFF', spot: '#8A8A8A', dark: '#000000', tongue: '#FFFFFF' }
  }[mode];
  // Zwei gegenläufige Bögen ergeben zusammen eine Sanduhr; der vordere trägt den Kopf.
  return `
${c.bg ? `<rect width="1024" height="1024" fill="${c.bg}"/>` : ''}
<path d="M716 236C716 392 588 440 512 512C436 584 308 632 308 788" fill="none" stroke="${c.back}" stroke-width="112" stroke-linecap="round"/>
<path d="M308 788H716" fill="none" stroke="${c.back}" stroke-width="112" stroke-linecap="round"/>
<path d="M716 788C716 632 588 584 512 512C436 440 308 392 308 300" fill="none" stroke="${c.body}" stroke-width="112" stroke-linecap="round"/>
${[[664, 662], [576, 572], [448, 452], [360, 372]].map(([x, y]) => `<rect x="${x - 26}" y="${y - 26}" width="52" height="52" transform="rotate(45 ${x} ${y})" fill="${c.spot}"/>`).join('')}
<path d="M236 262C236 196 292 158 372 158H470C520 158 548 190 548 230C548 272 520 304 470 304H300C262 304 236 296 236 262Z" fill="${c.body}"/>
<circle cx="430" cy="214" r="26" fill="${c.dark}"/><circle cx="439" cy="206" r="9" fill="${c.spot}"/>
<path d="M548 238H616M616 238L652 212M616 238L652 264" fill="none" stroke="${c.tongue}" stroke-width="18" stroke-linecap="round"/>`;
}

export const LOGOS = { kante, blaupause, messwerk, abfahrt, raster, arbeit, hannahconda };
export const svg = (name, mode, size = 1024) =>
  `<svg xmlns="http://www.w3.org/2000/svg" width="${size}" height="${size}" viewBox="0 0 1024 1024">${LOGOS[name](mode)}</svg>`;
