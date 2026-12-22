// Original PLEIN AXE vector artwork. Run with Node 24 and the existing Resvg toolchain.
// The order reflects the persisted ids, including national sides 41–48.
import { strict as assert } from "node:assert";
import { createRequire } from "node:module";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { zstdCompressSync, zstdDecompressSync, constants } from "node:zlib";
const root = fileURLToPath(new URL("../", import.meta.url));
const require = createRequire(import.meta.url);
const { Resvg } = require(join(root, ".tools/menu-icons/node_modules/@resvg/resvg-js"));
const shared=join(root,"src/shared");
const output=join(shared,"CrestPages");
const work=join(root,"build/crest-proof");
for(const dir of [output,work]) mkdirSync(dir,{recursive:true});
const source=readFileSync(join(shared,"WorldCatalog.luau"),"utf8");
const table=name=>[...source.split("local "+name+" = {")[1].split("\n}")[0].matchAll(/\{([^{}]*)\}/g)].map(m=>JSON.parse("["+m[1].trim().replace(/,$/,"")+"]"));
const clubs=table("clubs").map(([,code,,base,trim])=>({code,base,trim}));
const nations=table("countries").map(([,code,base,trim])=>({code,base,trim,nation:true}));
const historical=readFileSync(join(shared,"Config.luau"),"utf8");
let i=0;
for(const [,code,col,trim] of historical.matchAll(/code = "([A-Z0-9]+)",\s+city = "[^"]+",\s+color = rgb\(([^)]+)\),\s+accent = rgb\(([^)]+)\)/g)){
 const rgb=c=>c.split(",").map(n=>Number(n).toString(16).padStart(2,"0")).join("");
 clubs[i++]={code,base:rgb(col),trim:rgb(trim)};
}
const catalog=[...clubs.slice(0,40),...nations.slice(0,8),...clubs.slice(40),...nations.slice(8)];
// The symbol and its composition are paired explicitly by team ID, never by
// the order of the player data. Both teams from the same city get their own
// silhouette. Clubs use civic motifs and the national sides get a gold seam.
const designs = [
 // Marseille, Lens, Lille, Paris; Reims, Clermont, Nantes, Grenoble.
 "port:mistral miner:mine arch:hound spire:paris",
 "split:cathedral round:volcano hoops:sail badge:peak",
 // England
 "medal:ship classic:phoenix wheels:wheel bar:rose",
 "flag:blade oval:heron stripes:hammer diamonds:anchor",
 // Spain and Italy
 "sash:crown quarters:dragon stripes:shell flag:tree",
 "split:bull round:volcano medal:serpent oval:duomo",
 // Germany and Brazil
 "diamonds:lozenge badge:beam hoops:lion round:hammer",
 "hoops:peak classic:palm flag:wave medal:mill",
 // Argentina and Japan
 "bar:star sash:sun stripes:gate arch:bridge",
 "medal:anchor port:wave split:stag classic:wing",
 // First national sides
 "arch:lily bar:lion classic:sun stripes:star",
 "split:eagle diamonds:globe hoops:sun medal:flower",
 // Spain and Italy
 "stripes:bridge split:gate hoops:orange port:wind",
 "oval:eagle classic:heron flag:cross round:wave",
 // Germany and Brazil
 "diamonds:wind medal:cathedral split:wheel port:sail",
 "arch:lion badge:tree stripes:star round:macaw",
 // Argentina and Japan
 "stripes:sun split:peak medal:mountain bar:wheel",
 "arch:bolt round:pine port:ship oval:flower",
 // Portugal and Netherlands
 "arch:eagle medal:bridge bar:castle split:beacon",
 "badge:book stripes:sail flag:tower hoops:mountain",
 "bar:gables split:bridge oval:bolt sash:gate",
 "port:wave flag:castle medal:heron classic:wind",
 // Belgium and Turkey
 "medal:iris stripes:swan sash:hammer classic:anchor",
 "arch:castle round:wheel badge:crown oval:oak",
 "oval:lion bar:castle hoops:wave split:eagle",
 "diamonds:mountain arch:stalk round:train flag:sun",
 // Morocco and Senegal
 "medal:beacon sash:gate classic:palm port:ship",
 "arch:rosette hoops:wave badge:gate stripes:peak",
 "round:tree bar:train flag:bridge classic:oak",
 "diamonds:star port:sun stripes:sail oval:stalk",
 // Mexico and USA
 "round:eagle stripes:peak arch:cathedral sash:volcano",
 "split:lion classic:gate badge:rosette medal:wave",
 "medal:liberty badge:wing split:flame arch:pine",
 "classic:oak port:palm bar:mountain oval:wheel",
 // Other national sides
 "diamonds:sail arch:lion bar:crown round:crescent",
 "classic:rosette split:tree oval:eagle flag:star",
].join(" ").split(" ");
assert.equal(i, 4);
assert.equal(catalog.length, 144);
assert.equal(catalog.length, designs.length);
// Guest clubs use their own colours and monogram. Keep each badge stable
// if another championship is added to the match selection later.
const guests=readFileSync(join(shared,"GuestClubs.luau"),"utf8");
const patterns=designs.slice();
for (const [,row] of guests.matchAll(/\{ ([^{}\n]+) \},/g)) {
 const [,code,,base,trim,,,,,,,,,ref]=JSON.parse("["+row+"]");
 catalog.push({code,base,trim});
 const style=patterns[ref % patterns.length].split(":")[0];
 const mark=code==="NAS"?"crescent":patterns[(ref*7+17) % patterns.length].split(":")[1];
 designs.push(style+":"+mark);
}

const paths={
 // Profiles, architecture and animals are original line work on a 40-unit grid.
 mistral: "M-3 -18Q-1 -9 -6 3L-18 6Z M0 -14Q11 -12 17 1Q9 -1 -3 2Q1 -6 0 -14Z M-21 9Q-3 3 21 4L15 10Q-3 7 -16 13Z M-13 16Q-1 10 14 13Q-4 14 -8 18Z",
 mine: "M-21 10L-7 -10L1 2L5 -4L10 -4L21 10H12L7 1L0 11L-8 -2L-15 10Z M-20 14H20V17H-20Z M5 -17A6 6 0 1 1 4.99 -17Z",
 hound: "M-18 -14Q-11 -15 -8 -11L-3 -13L0 -10L3 -13L8 -11Q11 -15 18 -14L16 -2L12 -7L12 3L15 10L8 16L0 11L-8 16L-15 10L-12 3L-12 -7L-16 -2Z M-10 -4L-2 -1L-5 1L-9 0Z M10 -4L2 -1L5 1L9 0Z M-5 4H5L3 7L0 9L-3 7Z",
 paris: "M-1 -22H1L3 -10L7 -7V-4H-7V-7L-3 -10Z M-6 -2H6L10 6H-10Z M-4 4H4L0 -1Z M-13 8H13L20 18H10Q0 3 -10 18H-20Z",
 cathedral: "M-16 14V-8L-11 -17L-6 -8V-3L0 -11L6 -3V-8L11 -17L16 -8V14H5V9Q5 6 0 3Q-5 6 -5 9V14Z M-12 -6H-10V1H-12Z M12 -6H10V1H12Z M-3 -2A3 3 0 1 0 3 -2A3 3 0 1 0 -3 -2",
 volcano: "M-21 13L-8 -6L-1 -4L5 -9L21 13H14L3 -2L0 1L-5 -1L-8 4L-4 3L-7 13Z M-4 13L-1 4L3 2L9 13Z M-11 -10L-14 -16L-6 -12L-4 -18L1 -15L8 -18L-1 -8Z",
 ship: "M-3 -19H8L3 -15H-1V5H-4V-15Z M-7 -9V5H-18Z M2 -12Q13 -6 14 4H2Z M-21 7H21L15 14L11 12L5 15L0 12L-4 15L-11 12L-15 14Z",
 wheel: "M0 -18A18 18 0 1 1 -.01 -18 M-2 -13Q-9 -12 -10 -7L-4 -4L-2 -5Z M2 -13Q9 -12 10 -7L4 -4L2 -5Z M12 -4Q14 0 12 4L6 1V-1Z M-12 -4Q-14 0 -12 4L-6 1V-1Z M-2 13Q-9 12 -10 7L-4 4L-2 5Z M2 13Q9 12 10 7L4 4L2 5Z M-2 0A2 2 0 1 0 2 0A2 2 0 1 0 -2 0",
 blade: "M-15 -15L-8 -13L13 8L16 5L18 8L8 18L5 16L8 13L-13 -8Z M15 -15L13 -8L6 -1L1 -6L8 -13Z M-6 1L-1 6L-8 13L-5 16L-8 18L-18 8L-16 5L-13 8Z",
 dragon: "M-17 16L-13 3L-18 5L-11 -6L-17 -6L-9 -11L-10 -16L2 -12L13 -17L9 -10L17 -2L13 3L6 -1L3 1L14 7L9 10L-2 6L3 16Z M-9 3Q-5 -6 1 -6Q-4 -1 -2 2Z M3 -8L9 -6L5 -4Z",
 serpent: "M-13 -14Q-4 -20 9 -15L18 -8L11 -5L4 -10L-5 -8L10 -2Q19 2 12 10Q6 16 -9 14L-5 17Q-19 18 -16 11Q-14 7 -7 8Q3 10 5 6L-11 -1Q-19 -5 -13 -14Z M5 -14L8 -13L9 -11H5Z M-8 -4L-12 -6Q-12 -10 -7 -12Q-10 -8 -8 -4Z",
 duomo: "M-19 15V-2L-16 -8L-13 -2L-9 -5L-7 -13L-4 -7L0 -20L4 -7L7 -13L9 -5L13 -2L16 -8L19 -2V15H5V9L0 4L-5 9V15Z M-14 2H-11V9H-14Z M11 2H14V9H11Z M0 -5A3 3 0 1 1 -.1 -5",
 lozenge: "M0 -20L6 -10L0 0L-6 -10Z M9 -10L15 0L9 10L3 0Z M-9 -10L-15 0L-9 10L-3 0Z M0 20L6 10L0 0L-6 10Z",
 beam: "M-17 10H17V15H-17Z M-14 7V-8L-8 -3L-4 -13L2 -8L9 -16V-8L17 -12V7H12V2H7V7H2V2H-3V7H-8V2H-11V7Z",
 wing: "M-20 -13L20 -6L16 -1L-3 -4L13 3L9 7L-2 4L5 12L0 16L-12 3L-14 -3L-18 -6L-14 -7Z",
 cross: "M-4 -17H4V-4H17V4H4V17H-4V4H-17V-4H-4Z",
 macaw: "M-8 -5Q-4 -20 10 -16Q17 -14 18 -5Q14 -9 6 -6Q10 -3 9 2L5 1Q6 11 -3 17L-3 10L-17 18L-10 5L-19 9Z M-5 0L2 -3L-5 7Z M0 -12L7 -12L3 -9Z",
 gables: "M-18 15V-4L-12 -11L-6 -4V-10H-3V-15H3V-10H6V-4L12 -11L18 -4V15H3V6H-3V15Z M-14 -2H-11V5H-14Z M-2 -6H2V1H-2Z M11 -2H14V5H11Z",
 iris: "M0 -19Q9 -15 1 3Q10 -11 18 -5Q17 5 5 7L9 13L4 13L0 18L-4 13L-9 13L-5 7Q-17 5 -18 -5Q-10 -11 -1 3Q-9 -15 0 -19Z M3 6L13 -2Q9 -4 3 6Z M-3 6L-13 -2Q-9 -4 -3 6Z",
 train: "M-14 -9Q-14 -16 -5 -16H5Q14 -16 14 -9V7L10 10L16 16H8L5 11H-5L-8 16H-16L-10 10L-14 7Z M-10 -10H-2V-3H-10Z M2 -10H10V-3H2Z M-10 2H-5V6H-10Z M5 2H10V6H5Z",
 rosette: "M-8 -8V-16H-1L5 -21L10 -15H17V-7L21 -1L16 4V12H8L2 18L-4 12H-12V5L-18 -2Z M-6 -7H0L5 -13L8 -6H12L8 0L10 6L4 5L0 11L-4 5L-9 6L-7 1L-12 -4H-6Z",
 liberty: "M-10 16L-8 -4L-13 -6L-13 -9H6V-6L1 -4L6 16Z M-9 -11Q-14 -16 -7 -21Q-6 -16 -3 -15L1 -20L4 -11Z M9 -4L19 -7L13 -1Z M8 3L18 7L10 8Z",
 flame: "M-4 17Q-20 12 -14 -7L-10 -2Q-12 -12 2 -19Q0 -7 7 -5L11 -12Q22 10 4 17Q9 8 0 2Q-8 7 -4 17Z",
 heron:"M-19 -14 Q-3 -14 5 -4 L3 -9 Q7 -19 17 -13 L23 -10 L14 -9 Q15 3 6 6 L-2 17 L-1 7 L-14 11 L-5 2 L-15 -1 L-9 -3 Z M7 -11 L11 -12 L10 -10 Z",
 lion:"M-16 -7 L-9 -16 L4 -16 L14 -10 L10 -10 L11 -5 L18 -2 L16 4 L8 4 L5 7 L13 7 L10 11 L3 11 L-6 18 L-6 11 L-14 13 L-11 5 L-18 6 L-14 -1 L-19 -1 Z M-7 -10 L-1 -5 L-3 -11 Z M4 -7 L9 -5 L5 -4 Z M-10 5 L-3 1 L-4 5 L-10 9 Z",
 lynx:"M-17 -17 L-6 -10 L0 -12 L6 -10 L17 -17 L14 -2 L18 2 L10 10 L9 6 L0 17 L-9 6 L-10 10 L-18 2 L-14 -2 Z M-12 -4 L-3 -1 L-4 2 L-9 1 Z M12 -4 L3 -1 L4 2 L9 1 Z M-4 6 L4 6 L0 11 Z",
 crown:"M-19 -11 L-9 -3 L0 -16 L9 -3 L19 -11 L14 7 H-14 Z M-14 10 H14 L12 14 H-12 Z M-3 0 L0 -4 L3 0 L0 4 Z",
 wave:"M-20 7 Q-13 6 -8 -4 Q2 -23 20 -7 Q6 -10 8 -1 L14 -1 Q10 5 1 4 Q-3 1 2 -6 Q-5 -3 -6 6 Q-13 11 -20 7 Z M-17 11 Q-9 12 -5 8 Q3 12 16 6 Q8 18 -5 13 L-14 15 Z",
 anvil:"M-20 -9 H-6 V-12 H19 V-5 Q9 -4 7 0 Q7 7 13 9 L15 14 H-14 L-11 9 Q-5 8 -6 0 Q-16 0 -20 -9 Z M-4 -5 H14 L9 -2 H-4 Z",
 hammer:"M-15 -14 L-4 -16 L11 -2 L7 3 L2 0 L-12 16 L-16 12 L-1 -3 L-7 -9 L-16 -7 Z M8 -15 L17 -9 L17 -1 L10 -8 L6 -5 L2 -9 Z M5 7 L9 3 L17 12 L13 16 Z",
 star:"M0 -19 L5 -6 L19 -6 L8 3 L12 17 L0 9 L-12 17 L-8 3 L-19 -6 L-5 -6 Z M0 -8 L-2 -2 L-8 -2 L-3 1 L-5 7 L0 4 L5 7 L3 1 L8 -2 L2 -2 Z",
 castle:"M-15 13 V-10 H-11 V-6 H-8 V-10 H-5 V-2 H-3 V-16 H1 V-13 H4 V-16 H7 V-2 H9 V-10 H12 V-6 H15 V-10 H18 V13 H6 V7 A5 5 0 0 0 -4 7 V13 Z M0 -8 H4 V-4 H0 Z",
 gate:"M-16 14 L-14 -8 L0 -16 L14 -8 L16 14 H7 V4 A7 7 0 0 0 -7 4 V14 Z M-10 -5 L0 -11 L10 -5 Z",
 tower:"M-15 14 L-13 10 H-10 L-7 -9 L-10 -13 H-5 V-16 H5 V-13 H10 L7 -9 L10 10 H13 L15 14 Z M-2 -7 H2 V-1 H-2 Z M-3 10 V6 A3 3 0 0 1 3 6 V10 Z",
 anchor:"M-2 -5 A6 6 0 1 1 2 -5 V-2 H10 V2 H2 V10 Q9 10 13 5 L9 4 L18 -1 L17 9 L15 8 Q7 14 0 17 Q-7 14 -15 8 L-17 9 L-18 -1 L-9 4 L-13 5 Q-9 10 -2 10 V2 H-10 V-2 H-2 Z M-3 -11 A3 3 0 1 0 3 -11 A3 3 0 1 0 -3 -11",
 sail:"M-17 5 L-3 -17 V4 Z M0 -15 Q16 -5 15 3 L0 4 Z M-19 8 L19 5 L11 12 L-12 14 Z",
 peak:"M-20 11 L-7 -13 L-2 -6 L3 -16 L20 11 L4 9 L1 13 Z M-6 1 L2 -10 L10 1 L4 -2 L1 2 L-1 -2 Z",
 mountain:"M-21 12 L-11 -7 L-6 -1 L1 -16 L21 12 H13 L1 -6 L-9 12 Z M-4 12 L2 2 L9 12 Z",
 eagle:"M-20 -14 L-4 -6 L-2 -13 L6 -13 L11 -9 L5 -8 L6 -5 L21 -14 L17 -5 L8 0 L16 -2 L11 5 L4 5 L8 13 L0 18 L-8 13 L-4 5 L-11 5 L-16 -2 L-8 0 L-17 -5 Z",
 phoenix:"M-18 -15 L-5 -4 L-9 -15 L-1 -8 L3 -17 L6 -5 L19 -14 Q16 0 8 4 L15 3 L3 12 L0 18 L-3 12 L-15 3 L-8 4 Q-16 0 -18 -15 Z M-4 0 L0 9 L5 -1 L0 2 Z",
 bull:"M-18 -16 Q-15 -7 -5 -11 H5 Q15 -7 18 -16 Q22 -7 11 -4 L16 -2 L10 0 L7 12 L0 16 L-7 12 L-10 0 L-16 -2 L-11 -4 Q-22 -7 -18 -16 Z M-8 -3 L-2 1 L-7 1 Z M8 -3 L2 1 L7 1 Z M-5 8 H5 V11 H-5 Z",
 stag:"M-18 -16 L-12 -8 L-12 -16 L-8 -6 L-4 -4 L-5 -12 L0 -3 L5 -12 L4 -4 L8 -6 L12 -16 L12 -8 L18 -16 L16 -7 L8 -2 L17 -2 L8 3 L5 11 L0 17 L-5 11 L-8 3 L-17 -2 L-8 -2 L-16 -7 Z M-5 3 L-1 4 L-3 6 Z M5 3 L1 4 L3 6 Z",
 swan:"M-18 -8 Q-9 -2 -1 -2 L8 4 Q12 1 6 -8 Q3 -11 0 -7 L1 -13 Q10 -20 13 -9 Q19 2 11 9 Q-6 19 -17 -1 L-9 1 Z",
 bolt:"M1 -17 H14 L4 -3 H15 L-10 18 L-4 4 H-15 Z",
 beacon:"M-6 11 L-3 -4 H4 L7 11 H14 V15 H-14 V11 Z M-5 -7 V-12 L0 -17 L5 -12 V-7 Z M-8 -11 L-19 -15 V-6 Z M8 -11 L19 -15 V-6 Z",
 bridge:"M-19 -2 H-13 V-13 H-8 V-7 Q0 0 8 -7 V-13 H13 V-2 H19 V3 H13 V12 H8 V3 H-8 V12 H-13 V3 H-19 Z",
 pine:"M0 -18 L11 -5 H6 L15 4 H9 L18 11 H3 V16 H-3 V11 H-18 L-9 4 H-15 L-6 -5 H-11 Z",
 tree:"M-3 15 L-1 5 Q-17 9 -16 -2 Q-15 -8 -10 -8 Q-8 -15 -3 -13 Q5 -20 11 -9 Q19 -8 16 1 Q13 7 2 5 L5 15 Z M-10 -3 L-2 3 L0 0 L8 -5 L1 -3 L0 -9 L-2 -1 Z",
 palm:"M-4 16 Q1 7 -1 -5 L-13 7 Q-14 -2 -7 -6 L-19 -4 Q-15 -13 -6 -10 L-11 -16 Q-2 -16 0 -10 Q6 -18 13 -16 L8 -10 Q16 -11 19 -3 L7 -6 Q16 2 10 7 L2 -4 Q5 7 2 16 Z",
 book:"M-17 -12 Q-9 -15 -2 -8 V13 Q-10 6 -17 9 Z M17 -12 Q9 -15 2 -8 V13 Q10 6 17 9 Z",
 lily:"M-2 4 Q-11 -10 0 -18 Q11 -10 2 4 Q9 -11 16 -4 Q19 2 10 7 Q14 -2 5 4 L6 8 H2 L6 11 L0 17 L-6 11 L-2 8 H-6 L-5 4 Q-14 -2 -10 7 Q-19 2 -16 -4 Q-9 -11 -2 4 Z",
 crescent:"M10 -14 A17 17 0 1 0 10 14 A14 14 0 0 1 10 -14 Z M10 -9 L13 -3 L20 -3 L15 2 L17 9 L10 5 L4 9 L6 2 L1 -3 L8 -3 Z",
 wind:"M-18 -9 Q-3 -4 9 -15 Q20 -16 17 -7 Q16 -3 11 -5 Q16 -11 9 -10 Q-6 1 -18 -9 Z M-20 -2 Q-5 5 13 -3 L17 1 Q-7 10 -20 -2 Z M-15 6 Q-1 12 8 6 Q16 7 10 14 Q9 10 5 12 Q-8 16 -15 6 Z",
};

function emblem(kind){
 const sym=paths[kind];
 if(sym)return '<path fill-rule="evenodd" d="'+sym+'"/>';
 const radial=(n,d)=>Array.from({length:n},(_,i)=>'<path d="'+d+'" transform="rotate('+360*i/n+')"/>').join("");
 const disc=r=>'<circle r="'+r+'"/>';
 switch(kind){
 case "sun": return disc(10)+radial(12,"M-2 12 L0 21 L2 12 Z");
 case "mill":return disc(3)+radial(4,"M-1 0 V-19 H-9 L-5 -6 H-1 Z");
 case "rose":return disc(5)+radial(5,"M-10 -10 Q-11 -22 0 -16 Q11 -22 10 -10 L6 -5 Q0 -10 -6 -5 Z");
 case "flower":return radial(8,"M0 -5 Q-11 -12 0 -20 Q11 -12 0 -5 Z")+disc(3);
 case "globe":return '<g fill="none" stroke="currentColor" stroke-width="2.6"><circle r="17"/><ellipse rx="7" ry="17"/><path d="M-17 0H17 M-14 -10Q0 -7 14 -10 M-14 10Q0 7 14 10"/></g>';
 case "fog":return '<path d="M-18 1 Q-22 -8 -12 -9 Q-5 -22 6 -12 Q20 -13 18 1 Z M-19 5H10L7 9 H-15Z M-9 12H17L13 16H-5Z"/>';

 case "oak":return '<path d="M-3 17 L-2 6 Q-21 7 -14 -5 Q-14 -15 -6 -12 Q1 -25 7 -12 Q16 -13 13 -5 Q23 7 2 6 L3 17Z"/>';
 case "orange":return '<circle cy="4" r="13"/><path d="M1 -10 Q6 -21 18 -17 Q13 -8 1 -10 M-2 -10 Q-9 -18 -14 -14 Q-11 -8 -2 -10"/>';
 case "shell":return Array.from({length:7},(_,i)=>'<path transform="rotate('+((i-3)*20)+' 0 11)" d="M0 11 L-3 -10 Q0 -19 3 -10 Z"/>').join("")+'<path d="M-7 16L0 9L7 16Z"/>';
 case "stalk":return '<path d="M-1 -8H1V20H-1Z M0 -5Q-6 -12 0 -20 Q6 -12 0 -5"/>'+[-1,1].map(s=>'<g transform="scale('+s+' 1)"><path d="M1 0Q1 -10 12 -12 Q12 -3 1 0 M1 8Q1 1 13 -3 Q12 6 1 8 M1 16Q2 8 11 7 Q10 15 1 16"/></g>').join("");
 default:throw Error(kind);
 }
}

// Original condensed capitals. Closed outlines avoid platform font fallback
// and preserve the counters of a 3-letter monogram at small UI scales.
const glyphs = {
 A:"M0 16L3 0H9L12 16H8.5L8 13H4L3.5 16ZM4.4 10H7.6L6 2Z",
 B:"M0 0H9L12 3V6L10 8L12 10V13L9 16H0ZM3.5 3V6.5H7.5L8.5 5.5V4L7.5 3ZM3.5 9.5V13H7.5L8.5 12V10.5L7.5 9.5Z",
 C:"M12 6H8.5V4L7.5 3H4.5L3.5 4V12L4.5 13H7.5L8.5 12V10H12V13L9 16H3L0 13V3L3 0H9L12 3Z",
 D:"M0 0H9L12 3V13L9 16H0ZM3.5 3V13H7.5L8.5 12V4L7.5 3Z",
 E:"M0 0H12V3H3.5V6.5H10V9.5H3.5V13H12V16H0Z",
 F:"M0 0H12V3H3.5V7H10V10H3.5V16H0Z",
 G:"M12 5H8.5V4L7.5 3H4.5L3.5 4V12L4.5 13H8.5V10H6V7H12V16H3L0 13V3L3 0H9L12 3Z",
 H:"M0 0H3.5V6H8.5V0H12V16H8.5V9.5H3.5V16H0Z",
 I:"M0 0H8V3H6V13H8V16H0V13H2V3H0Z",
 J:"M12 0V13L9 16H3L0 13V9H3.5V12L4.5 13H7.5L8.5 12V3H4V0Z",
 K:"M0 0H3.5V7L8.5 0H12.5L7 7L13 16H8.5L4.5 10L3.5 11V16H0Z",
 L:"M0 0H3.5V13H11V16H0Z",
 M:"M0 0H4L7 7L10 0H14V16H10.6V6.5L7 14L3.4 6.5V16H0Z",
 N:"M0 0H3L8.5 9V0H12V16H9L3.5 7V16H0Z",
 O:"M0 3L3 0H9L12 3V13L9 16H3L0 13ZM3.5 4V12L4.5 13H7.5L8.5 12V4L7.5 3H4.5Z",
 P:"M0 0H9L12 3V8L9 11H3.5V16H0ZM3.5 3V8H7.5L8.5 7V4L7.5 3Z",
 Q:"M0 3L3 0H9L12 3V13L10.5 14.5L13 17H9L8 16H3L0 13ZM3.5 4V12L4.5 13H7L5 10H8.5V4L7.5 3H4.5Z",
 R:"M0 0H9L12 3V8L9 11L13 16H8.5L5 11H3.5V16H0ZM3.5 3V8H7.5L8.5 7V4L7.5 3Z",
 S:"M12 5H8.5V4L7.5 3H4.5L3.5 4V5.5L12 8.5V13L9 16H3L0 13V11H3.5V12L4.5 13H7.5L8.5 12V10.5L0 7.5V3L3 0H9L12 3Z",
 T:"M0 0H12V3.5H8V16H4V3.5H0Z",
 U:"M0 0H3.5V12L4.5 13H7.5L8.5 12V0H12V13L9 16H3L0 13Z",
 V:"M0 0H3.5L6 12L8.5 0H12L8.5 16H3.5Z",
 W:"M0 0H3.5L4.5 10L6.5 3H9.5L11.5 10L12.5 0H16L14 16H10L8 9L6 16H2Z",
 X:"M0 0H4L6 5L8 0H12L8 8L12 16H8L6 11L4 16H0L4 8Z",
 Y:"M0 0H4L6 6L8 0H12L8 10V16H4V10Z",
 Z:"M0 0H12V3L4 13H12V16H0V13L8 3H0Z",
};
const widths = {I:8,K:13,L:11,M:14,Q:13,R:13,W:16};
const path = (d,fill) => `<path d="${d}" fill="${fill}" fill-rule="evenodd"/>`;
const group = (inner,transform) => `<g transform="${transform}">${inner}</g>`;
const place = (inner,x,y,scale=1) => group(inner,`translate(${x} ${y}) scale(${scale})`);
const ellipse = (x,y,w,h,fill) => `<ellipse cx="${x}" cy="${y}" rx="${w}" ry="${h}" fill="${fill}"/>`;
const disc = (x,y,r,fill) => ellipse(x,y,r,r,fill);
const pair = (inner) => inner + group(inner, "translate(100 0) scale(-1 1)");

function letters(code, centerY, height, maxWidth, fill, spacing=2.5) {
 let line="",width=0;
 for(const c of code) {
  assert(glyphs[c], "Unknown glyph "+c);
  if (width) width+=spacing;
  line+=place(path(glyphs[c],fill),width,0);
  width+=widths[c]||12;
 }
 const scale=Math.min(maxWidth/width, height/16*1.12);
 return group(line,`translate(${50-width*scale/2} ${centerY-height/2}) scale(${scale} ${height/16})`);
}

// A single-color border paired with a contrasting keyline remains visible on
// grass, dark menus, and the host's kit. Plates are clipped inside that border.
const outlines = {
 port:"M6 9Q50 -2 94 9L90 60Q84 82 50 96Q16 82 10 60Z",
 miner:"M50 3L92 15V66L50 97L8 66V15Z",
 arch:"M8 22Q50 -14 92 22V47Q92 82 50 97Q8 82 8 47Z",
 spire:"M50 3L92 19L86 67L50 97L14 67L8 19Z",
 split:"M5 6H95L91 56Q89 81 50 96Q11 81 9 56Z",
 round:"M50 3 A47 47 0 1 1 49.999 3Z",
 medal:"M50 3 A47 47 0 1 1 49.999 3Z",
 wheels:"M50 3L73 8L92 27L97 50L92 73L73 92L50 97L27 92L8 73L3 50L8 27L27 8Z",
 classic:"M4 10Q30 13 50 2Q70 13 96 10L89 56Q87 83 50 97Q13 83 11 56Z",
 flag:"M5 6H95V44L90 67L76 85L50 96L24 85L10 67L5 44Z",
 hoops:"M9 10Q50 -1 91 10V52Q91 75 78 85Q50 107 22 85Q9 75 9 52Z",
 oval:"M50 3 A39 47 0 1 1 49.999 3Z",
 badge:"M16 5H84L94 16L90 60L75 81L50 96L25 81L10 60L6 16Z",
 sash:"M50 2L95 15L86 70L50 97L14 70L5 15Z",
 diamonds:"M50 3 A47 47 0 1 1 49.999 3Z",
 stripes:"M8 5H92V57Q92 85 50 96Q8 85 8 57Z",
 quarters:"M50 4Q68 12 95 8L91 64L80 78L50 96L20 78L9 64L5 8Q32 12 50 4Z",
 bar:"M50 3L93 12L90 53L81 79L50 97L19 79L10 53L7 12Z",
};
const cream="#fffaf0", navy="#0b1830", gold="#ffcf62";
function lightness(color){
 return [1,3,5].reduce((v,k,i)=>v+parseInt(color.slice(k,k+2),16)*[.26,.62,.12][i],0);
}
function contrast(color) {return lightness(color)>143?navy:cream}
function crest({code,base,trim,nation},index){
 const [style,mark]=designs[index].split(":");
 assert(outlines[style] && base && trim, "Missing design "+index);
 const bg="#"+base, alt="#"+trim, ink=contrast(bg);
 const accent=Math.abs(lightness(bg)-lightness(alt))>66 ? alt : ink;
 const rim=nation?gold:alt;
 const symbol=(y,k,paint=ink,kind=mark)=>place(`<g fill="${paint}" color="${paint}">${emblem(kind)}</g>`,50,y,k);
 const word=(y,h,w,paint=ink)=>letters(code,y,h,w,paint);
 const outer=(scale,fill)=>`<path d="${outlines[style]}" transform="translate(50 50) scale(${scale}) translate(-50 -50)" fill="${fill}"/>`;
 const star=(x,y,k,color)=>place(path("M0 -10L2.4 -3L10 -3L4 1.5L6 9L0 5L-6 9L-4 1.5L-10 -3L-2.4 -3Z",color),x,y,k);
 const stripes=(wide,color)=>Array.from({length:5},(_,i)=>path(`M${10+20*i-wide/2} -2h${wide}v104h-${wide}Z`,color)).join("");
 const ring=(y,r,field,border,edge=2.4)=>disc(50,y,r,border)+disc(50,y,r-edge,field);
 const seams=(color)=>pair(path("M5 33L26 42L5 45Z M5 50L30 53L5 58Z",color));
 const band=(y,h,field,edge)=>path(`M0 ${y-h/2-2}H100v${h+4}H0Z`,edge)+path(`M0 ${y-h/2}H100v${h}H0Z`,field);
 let art="";
 switch(style) {
 case "port": // Wind-filled sails above two currents.
  art=path("M0 66Q25 55 50 64T100 62V100H0Z",accent)
     +path("M0 61Q25 50 50 59T100 57V60Q75 71 50 62T0 64Z",accent)
     +symbol(34,1.04,accent)+word(74,12,33,contrast(accent));
  break;
 case "miner":
  art=stripes(11,alt)+band(30,25,navy,gold)+word(30,16,56,gold)
     +path("M15 45H85V57L50 86L15 57Z",navy)+path("M15 46H85V48H15Z",gold)
     +path("M22 59L38 53L51 64L61 53L78 59L70 63L62 60L51 73L37 60L30 63Z",gold);
  break;
 case "arch":
  art=path("M0 56L50 72L100 56V100H0Z",alt)
     +pair(path("M0 45L33 59L0 52Z",alt))
     +star(50,78,.52,contrast(alt))+word(24,14,46)+symbol(50,.85);
  break;
 case "spire": // Spire in a red light shaft split by the river.
  art=path("M39 0H61V58H39Z",cream)+path("M42 0H58V51H42Z",alt)
     +path("M20 53L37 29L50 14L63 29L80 53Z",bg)
     +symbol(36,1.1,cream)
     +path("M0 54Q26 50 50 56T100 55V59Q74 66 50 60T0 58Z",alt)
     +word(69,12,37,cream)+path("M44 81H56L50 86Z",gold);
  break;
 case "split":
  art=stripes(13,alt)
     +band(22,25,bg,ink)+word(22,16,57)
     +ring(58,23,ink,bg,2)+symbol(58,.96,bg);
  break;
 case "round":
  art=disc(50,50,37,accent)+disc(50,50,34,bg)
     +word(33,14,46)+symbol(60,.78)+pair(star(10,50,.39,rim))
     +pair(path("M21 25Q30 12 46 10Q26 17 21 25M21 75Q30 88 46 90Q26 83 21 75",rim));
  break;
 case "hoops":
  art=band(23,14,alt,alt)+band(80,10,alt,alt)
     +band(48,17,alt,alt)+ring(36,22,bg,ink)
     +symbol(36,.94)+band(68,17,bg,bg)+word(68,14,48);
  break;
 case "badge":
  art=path("M0 0H100V27L50 33L0 27Z",alt)
     +word(21,14,51,contrast(alt))
     +pair(path("M0 50L50 81V87L0 56Z M0 60L50 90V104L0 73Z",alt))
     +symbol(54,.9);
  break;
 case "medal":
  art=disc(50,50,37,ink)+disc(50,50,34,bg)
     +pair(path("M14 30L23 24L18 33L10 40Z M11 44L17 39L16 48L9 53Z M10 57L17 53L19 62L13 66Z M15 70L21 66L28 77L22 79Z",rim))
     +word(68,14,43)+symbol(41,.92)+star(50,11,.38,rim)+star(50,89,.38,rim);
  break;
 case "classic":
  art=pair(path("M7 12L14 58L25 74L22 54L18 14Z",alt))
     +word(26,15,47)+symbol(54,.93)+star(50,79,.48,rim);
  break;
 case "wheels":
  art=ring(50,36,bg,rim)+symbol(37,.93)+band(69,22,ink,rim)
     +word(69,15,55,bg)+pair(star(10,49,.33,ink));
  break;
 case "bar":
  art=seams(alt)+symbol(34,1.03)+band(66,21,alt,bg)
     +word(66,15,50,contrast(alt))+path("M45 80H55L50 85Z",rim);
  break;
 case "flag":
  art=stripes(10,alt)+path("M12 0H88L76 54L50 72L24 54Z",bg)
     +path("M23 0H77V35H23Z",bg)+word(22,15,48)
     +ring(52,20,bg,ink,1.7)+symbol(52,.87);
  break;
 case "oval":
  art=stripes(11,alt)+ellipse(50,50,25,38,cream)+ellipse(50,50,22,35,bg)
     +symbol(38,.84)+word(64,14,33)+disc(50,76,2,ink);
  break;
 case "stripes":
  art=stripes(10,alt)+band(22,27,alt,ink)+word(22,17,55,contrast(alt))
     +ring(60,22,bg,ink)+symbol(60,.91);
  break;
 case "diamonds":
  art=disc(50,50,34,alt)+disc(50,50,31,bg)+symbol(38,.87)
     +band(66,20,alt,bg)+word(66,16,53,contrast(alt))
     +[0,30,60,90,270,300,330,180].map(a=>group(path("M50 9L56 13L50 17L44 13Z",rim),`rotate(${a} 50 50)`)).join("");
  break;
 case "sash":
  art=path("M0 68L100 -3V29L0 100Z",alt)
     +path("M0 63L100 -8V-5L0 66Z M0 102L100 31V34L0 105Z",alt)
     +ring(50,30,bg,ink)+symbol(40,.81)+word(62,14,39);
  break;
 case "quarters":
  art=stripes(10,alt)+path("M0 0H100V42L50 71L0 42Z",bg)
     +word(25,15,53,cream)+path("M9 33L50 37L91 33L50 40Z",gold)
     +ring(58,21,bg,gold,2)+symbol(58,.94,cream);
  break;
 default: throw Error("Unknown composition "+style);
 }
 return outer(1.015,navy)+outer(.98,cream)+outer(.937,navy)+outer(.902,rim)+outer(.845,bg)
     +`<clipPath id="crop${index}">${outer(.845,cream)}</clipPath><g clip-path="url(#crop${index})">${art}</g>`;
}
const svg=(w,h,children)=>new Resvg('<svg xmlns="http://www.w3.org/2000/svg" width="'+w+'" height="'+h+'" viewBox="0 0 '+w+' '+h+'">'+children+'</svg>',{font:{loadSystemFonts:false}}).render();
const panel=catalog.map(crest);
const raw=panel.map(inner=>svg(96,96,'<g transform="scale(.96)">'+inner+'</g>').pixels);
// Resvg exposes premultiplied RGBA. EditableImage expects straight channels.
// Unmultiply in the baker so soft edge pixels do not turn black on pale kits.
for (const px of raw) {
 let detail = 0;
 for(let k=0;k<px.length;k+=4){
  const a=px[k+3];
  if(a && a<255) for(let j=k;j<k+3;j++) px[j]=Math.min(255,Math.round(px[j]*255/a));
  if(a===255 && k/4%96>25 && k/4%96<70 && k/4/96>25 && k/4/96<70 && px[k]!==px[k-4]) detail++;
 }
 assert(detail>60,"Empty graphic inside crest");
}
const compressed=raw.map(px=>zstdCompressSync(px,{params:{[constants.ZSTD_c_compressionLevel]:12}}).toString("base64"));
assert.equal(new Set(compressed).size, catalog.length);
compressed.forEach((value,i)=>{
 const bytes=zstdDecompressSync(Buffer.from(value,"base64"));
 assert.equal(bytes.length,96*96*4);
 assert(bytes.equals(raw[i]));
 for(let k=0;k<96;k++) for(const edge of [k,96*k,96*k+95,9120+k])
  assert.equal(bytes[edge*4+3],0,"Artwork at boundary "+(i+1));
});
for(let i=0;i<compressed.length;i+=12){
 const page="P"+String(1+i/12).padStart(2,"0")+".luau";
 writeFileSync(join(output,page),"-- Generated by scripts/bake-club-crests.mjs\nreturn {\n"+compressed.slice(i,i+12).map(t=>'\t"'+t+'",\n').join("")+"}\n");
}
const sheet=panel.map((inner,i)=>'<g transform="translate('+i%12*100+' '+Math.floor(i/12)*100+')">'+inner+'</g>').join("");
writeFileSync(join(work,"sheet.png"),svg(1200,1200,'<rect width="1200" height="1200" fill="#16342d"/>'+sheet).asPng());
// The same capitals are used as filled polygons on the kits. This tiny
// converter deliberately accepts only the line commands used above.
function contours(data){
 const output=[];
 let x,y,points;
 const commands=data.match(/[MLHVZ][^MLHVZ]*/g);
 assert.equal(commands.join(""),data);
 for(const command of commands){
  const op=command[0], args=command.slice(1).trim().split(/\s+/).map(Number);
  if(op==="M"){ assert(!points); points=[]; }
  if(op==="Z"){ assert(points.length>=6); output.push("{"+points.join(", ")+"}"); points=null; continue; }
  if(op==="H") x=args[0];
  else if(op==="V") y=args[0];
  else [x,y]=args;
  assert(Number.isFinite(x) && Number.isFinite(y));
  points.push(x,y);
 }
 assert(!points);
 return "{ "+output.join(", ")+" }";
}
const caps=Object.entries(glyphs).map(([c,data])=>"\t"+c+" = "+contours(data)+",");
writeFileSync(join(shared,"KitLetters.luau"),"-- Generated by scripts/bake-club-crests.mjs\nreturn {\n"+caps.join("\n")+"\n}\n");
console.log(catalog.length,new Set(compressed).size,compressed.join("").length);
