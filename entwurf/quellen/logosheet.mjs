import { LOGOS, svg } from './logos.mjs';
import fs from 'fs';
const names = Object.keys(LOGOS);
let html = '<body style="margin:0;background:#8a8f98;font:14px sans-serif"><div style="display:grid;grid-template-columns:repeat(7,200px);gap:16px;padding:16px">';
for (const m of ['light', 'dark', 'tinted']) for (const n of names)
  html += `<div style="width:200px;height:200px;border-radius:45px;overflow:hidden;background:${m === 'light' ? 'none' : m === 'dark' ? '#17171a' : '#000'}">${svg(n, m, 200)}</div>`;
for (const n of names) html += `<div style="display:flex;gap:12px;align-items:end"><div style="width:60px;height:60px;border-radius:13px;overflow:hidden">${svg(n, 'light', 60)}</div><div style="width:29px;height:29px;border-radius:6px;overflow:hidden">${svg(n, 'light', 29)}</div></div>`;
fs.writeFileSync('/home/claude/design/shots/logos.html', html + '</div></body>');
