// One-off: identify CheckPoint field offsets by observing how they move.
import { PGlite } from "@electric-sql/pglite";
import { cpSync, readFileSync } from "node:fs";

const dir = ".pglite-probe";
cpSync(".pglite-fresh.orig", dir, { recursive: true });

const read = () => {
  const b = readFileSync(`${dir}/global/pg_control`);
  const out = {};
  for (const off of [56, 60, 64, 68, 72, 76, 80, 84, 88, 92, 96]) {
    out[off] = b.readUInt32LE(off);
  }
  return out;
};

console.log("before:", JSON.stringify(read()));

const db = new PGlite(dir);
await db.waitReady;
for (let i = 0; i < 5; i++) {
  await db.query("begin");
  await db.query("commit");
}
await db.query("create table probe_t(a int)");
await db.query("insert into probe_t values (1)");
await db.close();

console.log("after :", JSON.stringify(read()));
