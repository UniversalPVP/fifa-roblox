// Import only the ten locally acquired, credited still photos. No runtime network.
const fs = require("node:fs");
const path = require("node:path");
const zlib = require("node:zlib");
const sharp = require("sharp");
const sources = require("./sources.json");
const root = path.resolve(__dirname, "../../..");
// For reproducing the historical 2.80 photo gallery only. Keep the current build free of photos.
const folder = path.join(root, "build/QA280/ArchivePhotos");
const originals = process.argv[2] || path.join(root, "build/QA280/Sources");

async function build() {
  fs.mkdirSync(folder, {recursive:true});
  for (const [i, source] of sources.entries()) {
    // Match the native aspect ratio. Only the ImageLabel determines framing.
    const {info, data} = await sharp(path.join(originals, source.file))
      .resize(256,320,{fit:"inside",withoutEnlargement:true})
      .toColourspace("srgb").ensureAlpha().raw().toBuffer({resolveWithObject:true});
    const bytes = zlib.zstdCompressSync(data);
    if (info.channels !== 4 || !data.equals(zlib.zstdDecompressSync(bytes))) throw Error(source.name);
    const code = [
      "-- Static photo only, imported by scripts/portraits/archives280/import.cjs",
      "-- " + source.author + " / " + source.license + " / " + source.terms,
      "-- " + source.url,
      "return table.freeze({",
      "    credit = " + JSON.stringify(source.author+"  ·  "+source.license) + ",",
      "    title = " + JSON.stringify(source.name) + ",",
      "    size = Vector2.new(" + info.width + ", " + info.height + "),",
      '    data = "' + bytes.toString("base64") + '",',
      "})", ""
    ].join("\n");
    fs.writeFileSync(path.join(folder, "Archive"+(i+1)+".luau"), code);
    console.log(source.name, info.width, info.height, bytes.length);
  }
}
build().catch(e=>{ console.error(e); process.exitCode = 1; });
