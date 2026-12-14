import { readFileSync } from "node:fs";

const dir = ".pglite-data";
const hex = (b, o, n) =>
  Array.from(b.subarray(o, o + n)).map((x) => x.toString(16).padStart(2, "0")).join(" ");

const seg1 = readFileSync(`${dir}/pg_wal/000000010000000000000001`);
const pages = seg1.length / 8192;

// pages with zero magic
const zero = [];
for (let i = 0; i < pages; i++) if (seg1.readUInt16LE(i * 8192) === 0) zero.push(i);
console.log("zero-magic pages:", zero.length, zero.slice(0, 60).join(","), zero.length > 60 ? "..." : "");

// raw header of page 0 and page 1
console.log("\npage0 hdr:", hex(seg1, 0, 48));
console.log("page1 hdr:", hex(seg1, 8192, 48));
console.log("page2 hdr:", hex(seg1, 16384, 48));

// checkpoint location
const LSN = 0x1eaf298;
const fileOff = LSN - 0x1000000;
const pg = Math.floor(fileOff / 8192);
const inPg = fileOff % 8192;
console.log(`\ncheckpoint LSN 0/1eaf298 -> page ${pg}, offset ${inPg}`);
console.log("page hdr:", hex(seg1, pg * 8192, 48));
console.log("at LSN  :", hex(seg1, pg * 8192 + inPg, 96));
console.log("page ${pg} first 64:", hex(seg1, pg * 8192, 64));

// find pages whose header pageaddr matches expectation
let mismatch = 0;
for (let i = 0; i < pages; i++) {
  const addr = Number(seg1.readBigUInt64LE(i * 8192 + 8));
  if (addr !== 0x1000000 + i * 8192) mismatch++;
}
console.log("\npages with unexpected pageaddr:", mismatch);

// segment 2
const seg2 = readFileSync(`${dir}/pg_wal/000000010000000000000002`);
let s2nonzero = 0;
for (let i = 0; i < seg2.length; i++) if (seg2[i] !== 0) { s2nonzero = i; break; }
console.log("segment2 first nonzero byte:", s2nonzero, "hdr:", hex(seg2, 0, 32));
