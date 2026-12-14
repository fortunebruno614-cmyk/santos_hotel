// One-off forensic helper: dump pg_control + scan WAL pages/records.
import { readFileSync, readdirSync, statSync } from "node:fs";

const dir = ".pglite-data";

const hex = (buf, off, len) =>
  Array.from(buf.subarray(off, off + len))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join(" ");

const u32 = (b, o) => b.readUInt32LE(o);
const u64 = (b, o) => Number(b.readBigUInt64LE(o));

// --- pg_control ---
const ctl = readFileSync(`${dir}/global/pg_control`);
console.log("pg_control size", ctl.length);
console.log("first 96 bytes:", hex(ctl, 0, 96));
console.log("system_identifier", u64(ctl, 0));
console.log("pg_control_version", u32(ctl, 8));
console.log("catalog_version_no", u32(ctl, 12));
console.log("state", u32(ctl, 16));
console.log("time(i64)", Number(ctl.readBigInt64LE(24)));
console.log("checkPoint @32 =", "0/" + u64(ctl, 32).toString(16));
console.log("checkPointCopy.redo @40 =", "0/" + u64(ctl, 40).toString(16));
console.log("checkPointCopy.ThisTimeLineID @48 =", u32(ctl, 48));
console.log("checkPointCopy.PrevTimeLineID @52 =", u32(ctl, 52));

// --- WAL pages ---
for (const name of readdirSync(`${dir}/pg_wal`)) {
  const p = `${dir}/pg_wal/${name}`;
  if (statSync(p).isDirectory()) continue;
  const buf = readFileSync(p);
  if (buf.length < 8192) {
    console.log("WAL file", name, "size", buf.length);
    continue;
  }
  const pages = Math.floor(buf.length / 8192);
  let magicHist = {};
  let firstAddrs = [];
  for (let i = 0; i < Math.min(pages, 4096); i++) {
    const off = i * 8192;
    const magic = buf.readUInt16LE(off);
    magicHist[magic] = (magicHist[magic] || 0) + 1;
    if (i < 5 || i === pages - 1) {
      firstAddrs.push({
        page: i,
        magic: magic.toString(16),
        info: buf.readUInt16LE(off + 2),
        tlen: u32(buf, off + 4),
        pageaddr: "0/" + u32(buf, off + 8).toString(16),
        segno: u32(buf, off + 12),
        blksz: u32(buf, off + 16),
      });
    }
  }
  console.log(`\nWAL ${name} (${buf.length} bytes, ${pages} pages)`);
  console.log(" magic histogram:", JSON.stringify(magicHist));
  console.log(" sample pages:", JSON.stringify(firstAddrs, null, 1));
}
