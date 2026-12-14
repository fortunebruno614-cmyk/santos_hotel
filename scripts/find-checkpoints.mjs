// One-off: scan a WAL segment for checkpoint records using the CheckPoint
// struct layout recovered from pg_control (which we know is a real checkpoint).
import { readFileSync } from "node:fs";

const file = process.argv[2] || ".pglite-data/pg_wal/000000010000000000000001";
const buf = readFileSync(file);

// CheckPoint layout (from pg_control offset 40):
//  +0  redo (u64)          +8  ThisTimeLineID (u32)
//  +12 PrevTimeLineID      +16 fullPageWrites (bool)
//  +17 walLevel (bool)     +18 pad
//  +20 nextXidEpoch (i32)  +24 nextXid (u32)   +28 nextOid (u32)
//  +32 nextMulti (u32)     +36 nextMultiOffset (u32)
const u32 = (o) => buf.readUInt32LE(o);
const u64 = (o) => Number(buf.readBigUInt64LE(o));

const hits = [];
for (let p = 0; p + 40 <= buf.length; p++) {
  // distinctive: nextMulti == 32768 && nextMultiOffset == 1
  if (u32(p + 32) !== 0x8000 || u32(p + 36) !== 1) continue;
  // timelines both 1
  if (u32(p + 8) !== 1 || u32(p + 12) !== 1) continue;
  const redo = u64(p);
  if (redo < 0x1000000 || redo > 0x4000000) continue;
  const fpw = buf[p + 16];
  const wl = buf[p + 17];
  if (fpw > 1 || wl > 1) continue;
  const nextXid = u32(p + 24);
  const nextOid = u32(p + 28);
  if (nextXid > 100000000 || nextOid > 100000000) continue;
  hits.push({ p, redo: "0/" + redo.toString(16), nextXid, nextOid, fpw, wl });
}

console.log("candidates:", hits.length);
for (const h of hits) {
  console.log(`  offset ${h.p} (0x${h.p.toString(16)}) redo=${h.redo} nextXid=${h.nextXid} nextOid=${h.nextOid} fpw=${h.fpw} wl=${h.wl}`);
  for (const H of [16, 24, 32, 48]) {
    const s = h.p - H;
    if (s < 0) continue;
    const tot = u32(s);
    const xid = u32(s + 4);
    const info = buf[s + 8];
    const flag = buf[s + 9];
    const rmgr = buf.readUInt16LE(s + 10);
    console.log(`    hdr@-${H}: tot_len=${tot} xid=${xid} info=0x${info.toString(16)} flag=0x${flag.toString(16)} rmgr=${rmgr}`);
  }
}
