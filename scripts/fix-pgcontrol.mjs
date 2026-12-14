// One-off: locate pg_control's CRC field, patch `state`, recompute CRC32C.
// Usage: node scripts/fix-pgcontrol.mjs <pg_control path> [--state N] [--dry-run]
import { readFileSync, writeFileSync } from "node:fs";

const [, , file, ...rest] = process.argv;
if (!file) {
  console.error("usage: node scripts/fix-pgcontrol.mjs <pg_control> [--state N] [--dry-run]");
  process.exit(1);
}
const dry = rest.includes("--dry-run");
const stateArg = rest.includes("--state")
  ? Number(rest[rest.indexOf("--state") + 1])
  : null;

// CRC32C (Castagnoli), as used by PostgreSQL.
const TABLE = new Int32Array(256);
for (let n = 0; n < 256; n++) {
  let c = n;
  for (let k = 0; k < 8; k++) c = c & 1 ? 0x82f63b78 ^ (c >>> 1) : c >>> 1;
  TABLE[n] = c;
}
function crc32c(buf, len, start = 0) {
  let crc = -1;
  for (let i = start; i < len; i++) crc = TABLE[(crc ^ buf[i]) & 0xff] ^ (crc >>> 8);
  return (crc ^ -1) >>> 0;
}

const buf = readFileSync(file);
console.log("size", buf.length);

// Find the field holding CRC32C of its own prefix.
let found = -1;
for (let L = 64; L <= buf.length - 4; L++) {
  if (crc32c(buf, L) === buf.readUInt32LE(L)) {
    found = L;
    break;
  }
}
if (found < 0) {
  console.error("could not locate a CRC field matching its prefix");
  process.exit(2);
}
console.log("pg_control_crc offset =", found);
console.log("stored crc =", buf.readUInt32LE(found).toString(16));
console.log("state (u32@16) =", buf.readUInt32LE(16));

if (stateArg !== null) {
  buf.writeUInt32LE(stateArg, 16);
  buf.writeUInt32LE(crc32c(buf, found), found);
  console.log("new state =", stateArg, "new crc =", buf.readUInt32LE(found).toString(16));
  if (!dry) {
    writeFileSync(file, buf);
    console.log("written");
  } else {
    console.log("dry run, not written");
  }
}
