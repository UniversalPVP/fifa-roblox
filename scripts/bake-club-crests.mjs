// Original PLEIN AXE vector artwork. Run with Node 24 and the existing Resvg toolchain.
// The order reflects the persisted ids, including national sides 41–48.
import { createRequire } from "node:module";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { zstdCompressSync, constants } from "node:zlib";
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
for(const [,code,col,trim] of historical.matchAll(/code = "([A-Z]+)",\s+city = "[^"]+",\s+color = rgb\(([^)]+)\),\s+accent = rgb\(([^)]+)\)/g)){
 const rgb=c=>c.split(",").map(n=>Number(n).toString(16).padStart(2,"0")).join("");
 clubs[i++]={code,base:rgb(col),trim:rgb(trim)};
}
const catalog=[...clubs.slice(0,40),...nations.slice(0,8),...clubs.slice(40),...nations.slice(8)];
const marks=[
 "heron anvil wave sun castle stag sail mountain lion hammer tree anchor",
 "mill crown rose swan oak beacon wave bull phoenix sail mountain bridge",
 "anvil pine crown bolt star shell bolt sail fog bridge stalk eagle",
 "wave star lynx pine lily lion peak flower anvil orange mountain wave",
 "anvil orange peak sail rose eagle crown wave anchor eagle gate beacon",
 "sun tree wave bolt wave mountain eagle sun bolt pine sail flower",
 "globe bridge castle sun book sail tower palm mill hammer bolt crown",
 "pine castle lily wind flower swan hammer anchor gate rose mountain oak",
 "bridge castle wave eagle flower stalk orange sun beacon gate palm sail",
 "tower wave gate tree wind hammer bridge oak peak sun sail lily",
 "mountain peak sun lion lion gate flower wave anchor sun anvil pine",
 "star sail peak bolt globe mill crown crescent star lion eagle star",
].join(" ").split(" ");
if(catalog.length!==marks.length||i!==4) throw Error("Catalogue or historical clubs changed");
const paths={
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
const shapes=[
 "M8 5H92V49Q92 82 50 96 Q8 82 8 49Z",
 "M50 4A46 46 0 1 1 49.99 4Z",
 "M50 3L94 14L88 65L50 97L12 65L6 14Z",
 "M5 8Q31 13 50 3Q69 13 95 8L90 54Q84 82 50 96Q16 82 10 54Z",
 "M50 3Q70 3 90 14V67L68 89L50 96L32 89L10 67V14Q30 3 50 3Z",
 "M7 5H93L89 54L81 74L50 96L19 74L11 54Z",
];
function crest({code,base,trim,nation},index){
 const luma=c=>[0,2,4].reduce((v,k,i)=>v+parseInt(c.slice(k,k+2),16)*[.26,.62,.12][i],0);
 const dark="#0b1826",white="#fff9e8",gold="#ffd376";
 const bg="#"+base,accent="#"+trim,light=luma(base)>154;
 const ink=light?dark:white;
 const edge=nation?gold:Math.abs(luma(base)-luma(trim))>70?accent:ink;
 const shape=nation?3:(index*7+Math.floor(index/4)*3)%shapes.length;
 const shell=(scale,fill)=>'<path d="'+shapes[shape]+'" transform="translate(50 50) scale('+scale+') translate(-50 -50)" fill="'+fill+'"/>';
 const pattern=['M24 0H34V100H24Z M66 0H76V100H66Z','M-10 60L90 -12L114 7L5 85Z','M0 45H100V55H0Z M0 64H100V70H0Z','M50 0H100V100H50Z','M0 35L50 60L100 35V53L50 78L0 53Z','M40 0H60V100H40Z'][Math.floor(index/2)%6];
 const bottom= nation?'<path d="M50 73l2 5h6l-5 3 2 5-5-3-5 3 2-5-5-3h6Z" fill="'+gold+'"/>':'<path d="M43 79H57L50 84Z" fill="'+edge+'"/>';
 const contrast=light?white:dark;
 return shell(1.03,dark)+shell(.995,white)+shell(.945,dark)+shell(.88,edge)+shell(.82,bg)+
 '<clipPath id="crop'+index+'">'+shell(.815,white)+'</clipPath><g clip-path="url(#crop'+index+')">'+
 '<path d="'+pattern+'" fill="'+edge+'" opacity=".30"/>'+
 '<path d="M0 5H100V36Q50 32 0 36Z" fill="'+dark+'"/><path d="M0 36Q50 32 100 36" stroke="'+edge+'" stroke-width="1.6" fill="none"/>'+
 '<text x="50" y="31" text-anchor="middle" font-family="Arial" font-weight="bold" font-size="18" letter-spacing="1.2" fill="'+(nation?gold:white)+'">'+code+'</text>'+
 '<g transform="translate(50 56) scale(.97)" stroke-linejoin="round" fill="'+ink+'" color="'+ink+'" stroke="'+contrast+'" stroke-width=".75">'+emblem(marks[index])+'</g>'+bottom+'</g>';
}
const svg=(w,h,children)=>new Resvg('<svg xmlns="http://www.w3.org/2000/svg" width="'+w+'" height="'+h+'" viewBox="0 0 '+w+' '+h+'">'+children+'</svg>').render();
const panel=catalog.map(crest);
const raw=panel.map(inner=>svg(96,96,'<g transform="scale(.96)">'+inner+'</g>').pixels);
const compressed=raw.map(px=>zstdCompressSync(px,{params:{[constants.ZSTD_c_compressionLevel]:12}}).toString("base64"));
for(let i=0;i<compressed.length;i+=12){
 const page="P"+String(1+i/12).padStart(2,"0")+".luau";
 writeFileSync(join(output,page),"-- Generated by scripts/bake-club-crests.mjs\nreturn {\n"+compressed.slice(i,i+12).map(t=>'\t"'+t+'",\n').join("")+"}\n");
}
const sheet=panel.map((inner,i)=>'<g transform="translate('+i%12*100+' '+Math.floor(i/12)*100+')">'+inner+'</g>').join("");
writeFileSync(join(work,"sheet.png"),svg(1200,1200,'<rect width="1200" height="1200" fill="#16342d"/>'+sheet).asPng());
console.log(catalog.length,new Set(compressed).size,compressed.join("").length);
