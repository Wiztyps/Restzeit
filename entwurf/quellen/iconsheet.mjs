import fs from 'fs';
import { DESIGNS, app, einzeln, vergleich } from './icons2.mjs';
const css = `@font-face{font-family:Inter;src:url(file:///home/claude/design/fonts/node_modules/@fontsource-variable/inter/files/inter-latin-wght-normal.woff2);font-weight:100 900}`;
const local = (h) => h.replace(/<link[^>]+>/, '').replace(/<script src[^>]+><\/script>/, '').replace('<style>', `<style>${css}`);
for (const k of Object.keys(DESIGNS)) fs.writeFileSync(`/home/claude/design/shots/symbol-${k}.html`, local(einzeln(k)));
fs.writeFileSync('/home/claude/design/shots/symbol-vergleich.html', local(vergleich()));
