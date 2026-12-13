// Original PLEIN AXE diagrams. One transparent texture per device, no external asset IDs.
// Run with the same resvg installation as bake-menu-icons.mjs and Node 24.
import { createRequire } from "node:module";
import { zstdCompressSync } from "node:zlib";
import { writeFileSync } from "node:fs";
const require=createRequire(import.meta.url);
const {Resvg}=require("../.tools/menu-icons/node_modules/@resvg/resvg-js");
const defs = `<defs>
<linearGradient id="shell" x1="0" x2="0.2" y1="0" y2="1">
 <stop stop-color="#557468"/><stop offset=".18" stop-color="#314f44"/><stop offset=".72" stop-color="#203a31"/><stop offset="1" stop-color="#0b201a"/>
</linearGradient>
<linearGradient id="ivory" x1="0" x2=".3" y1="0" y2="1">
 <stop stop-color="#f8fff8"/><stop offset=".6" stop-color="#b9cfc5"/><stop offset="1" stop-color="#657d71"/>
</linearGradient>
<pattern id="grip" width="5" height="5" patternUnits="userSpaceOnUse"><circle cx="2" cy="2" r=".84" fill="#040e0a" opacity=".38"/></pattern></defs>`;
function pad(ps) {
 const half=ps?"M350 78 Q300 78 232 69 C158 55 145 146 132 212 C120 284 121 336 150 341 Q170 346 191 316 L226 263 Q241 248 275 254 H350":
 "M350 75 L238 75 C177 74 156 129 143 185 C128 244 112 328 146 338 C168 345 181 329 209 291 Q236 251 263 249 H350";
 const handle=ps?"M155 140 Q122 278 148 327 Q160 341 202 282 L229 246 Q189 252 155 140":"M169 128 C150 173 121 300 145 326 Q160 345 201 285 L233 247 Q172 222 169 128";
 const well=ps?"M350 110 L258 96 Q292 137 265 176 C246 202 239 223 218 272 Q244 248 270 263 Q303 272 323 246 H350":
 "M350 76 H238 Q210 82 195 103 Q262 81 305 105 H350";
 const side=`<path d="${half}" stroke="#c3d7cb" stroke-width="2" fill="url(#${ps?"ivory":"shell"})"/>
 <path d="${handle}" fill="url(#grip)" stroke="#091b14" stroke-opacity=".23"/>
 <path d="${well}" fill="#0c1e19"/>
 <circle cx="287" cy="220" r="44" fill="#0a1a15" stroke="#435e51" stroke-width="2"/>
 <circle cx="210" cy="145" r="56" fill="#0c1c17" stroke="#657f72" stroke-width="2"/>`;
 return side+`<g transform="translate(700,0) scale(-1,1)">${side}</g>
 <rect x="299" y="80" width="102" height="48" rx="10" stroke="#608374" fill="#101d19"/>
 <path d="M321 141H379" stroke="#62f58e" stroke-width="2" stroke-linecap="round"/>
 <path d="M333 186h34m-30 6h26m-21 6h16" stroke="#091812" stroke-width="3" stroke-linecap="round" stroke-dasharray="1 5"/>`;
}
const phone=`<rect x="11" y="8" width="678" height="340" rx="43" fill="#061510" stroke="#6b887b" stroke-width="3"/>
<rect x="20" y="17" width="660" height="322" rx="35" fill="#105536"/>
<path d="M120 18v320M210 18v320M300 18v320M390 18v320M480 18v320M570 18v320" stroke="#10472f" stroke-width="45"/>
<g fill="none" stroke="#9cc5ab" opacity=".58" stroke-width="1.6">
<path d="M350 40v276M73 40h554v276H73z M73 109h84v138H73m0-102h33v66H73M627 109h-84v138h84m0-102h-33v66h33M157 147q31 31 0 62M543 147q-31 31 0 62"/>
<circle cx="350" cy="178" r="48"/></g>
<circle cx="350" cy="178" r="4" fill="white"/><rect x="27" y="149" width="11" height="58" rx="6" fill="#04110b"/>
<path d="M306 330h88" stroke="#baced0" stroke-linecap="round" stroke-width="4"/>`;
const pc=`<rect x="4" y="44" width="535" height="267" rx="16" stroke="#507363" stroke-width="2" fill="url(#shell)"/>
<rect x="11" y="51" width="521" height="252" rx="10" fill="#081913"/>
<path d="M564 132 Q564 61 625 61 T686 132 L691 212 Q693 292 625 292 T559 212Z" fill="url(#shell)" stroke="#729386" stroke-width="2"/>
<path d="M562 163Q625 188 688 163M625 62V174" stroke="#081812" stroke-width="3" fill="none"/>
<path d="M602 224l14-20h9l-14 20zm14 0 14-20h9l-14 20zm14 0 14-20h5l-14 20z" fill="#8cae9c"/>`;
let data="-- Generated from scripts/bake-controls.mjs\nreturn {\n";
for (const [name,svg] of Object.entries({keyboard:pc,Xbox:pad(false),PlayStation:pad(true),touch:phone})){
 const image = new Resvg(`<svg xmlns="http://www.w3.org/2000/svg" width="980" height="497" viewBox="0 0 700 355">${defs}${svg}</svg>`).render();
 data += name+' = "'+zstdCompressSync(image.pixels).toString("base64")+'",\n';
}
writeFileSync(new URL("../src/client/ControlArt.luau",import.meta.url),data+"}\n");
