import fs from 'fs';
import { DRAFTS, svg } from './icons3.mjs';
const keys = process.argv[2] ? process.argv[2].split(',') : Object.keys(DRAFTS);
const box = (k, th, m, s) => `<span style="display:block;width:${s}px;height:${s}px;border-radius:${s * 0.2237}px;overflow:hidden;flex:none">${svg(k, th, m, s)}</span>`;
fs.writeFileSync('/home/claude/design/shots3/draft.html', `<!doctype html><meta charset="utf-8"><body style="margin:0;background:#E9EBF3;font:600 15px Inter,Arial;padding:24px"><div style="display:grid;grid-template-columns:repeat(5,1fr);gap:26px 20px">${keys.map((k) => `<div>${box(k, 'indigo', 'light', 230)}<div style="margin:10px 0 8px">${DRAFTS[k].n}</div><div style="display:flex;gap:8px;align-items:end">${box(k, 'indigo', 'dark', 60)}${box(k, 'indigo', 'light', 60)}${box(k, 'indigo', 'light', 29)}${box(k, 'tanne', 'light', 44)}</div></div>`).join('')}</div>`);
