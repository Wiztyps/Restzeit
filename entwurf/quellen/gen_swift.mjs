// Schreibt Shared/ThemePalettes.swift aus themes.mjs (eine Quelle für Entwurf und App)
import fs from 'fs';
import { THEMES, IDS, contrast } from './themes.mjs';
import { HM } from './hannahmarine.mjs';
import { extra } from './extra.mjs';
const order = ['page', 'card', 'raised', 'fill', 'line', 'ink', 'ink2', 'main', 'onMain', 'main2', 'accent', 'onAccent', 'soft', 'sand', 'over', 'good'];
const all = { ...THEMES, ...extra, hannahmarine: HM };
const name = (k) => k === 'sand' ? 'signal' : k;
const hex = (h) => '0x' + h.slice(1).toUpperCase();
let out = `// Automatisch erzeugt (Farbthemen aus dem Entwurf). Nicht von Hand ändern.\n\n/// Farben eines Themas in einer Helligkeitsstufe (0xRRGGBB).\nstruct ThemeShades {\n${order.map((k) => `    let ${name(k)}: UInt32`).join('\n')}\n}\n\nextension ThemeID {\n    var shades: (light: ThemeShades, dark: ThemeShades) {\n        switch self {\n`;
for (const [id, t] of Object.entries(all)) {
  const s = (m) => `ThemeShades(\n                    ${order.slice(0, 7).map((k) => `${name(k)}: ${hex(t[m][k])}`).join(', ')},\n                    ${order.slice(7).map((k) => `${name(k)}: ${hex(t[m][k])}`).join(', ')}\n                )`;
  out += `        case .${id}:\n            return (\n                light: ${s('light')},\n                dark: ${s('dark')}\n            )\n`;
}
out += '        }\n    }\n}\n';
fs.writeFileSync('/home/claude/restzeit/Shared/ThemePalettes.swift', out);
fs.writeFileSync('/home/claude/design/src/palettes.json', JSON.stringify(all, null, 1));
for (const [id, t] of Object.entries(all)) for (const m of ['light', 'dark']) {
  const c = t[m]; const p = { 'ink2/page': [c.ink2, c.page], 'ink2/card': [c.ink2, c.card], 'ink2/fill': [c.ink2, c.fill], 'accent/card': [c.accent, c.card], 'accent/page': [c.accent, c.page], 'accent/soft': [c.accent, c.soft], 'onMain/main': [c.onMain, c.main], 'onAccent/accent': [c.onAccent, c.accent], 'over/card': [c.over, c.card], 'good/card': [c.good, c.card] };
  const low = Object.entries(p).map(([n, q]) => [n, contrast(...q)]).filter(([, v]) => v < 4.5);
  if (low.length) console.log(id, m, low.map(([n, v]) => `${n} ${v.toFixed(2)}`).join(', '));
}
