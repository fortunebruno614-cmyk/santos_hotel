// One-off: create a pristine, cleanly-shut-down PGlite data directory that we
// can graft the existing heap files onto (pg_control needs a valid checkpoint
// record, which only a clean shutdown writes).
import { PGlite } from "@electric-sql/pglite";

const dir = process.argv[2] || ".pglite-fresh";
const db = new PGlite(dir);
await db.waitReady;
const r = await db.query("select version()");
console.log(r.rows[0].version);
await db.close();
console.log("closed cleanly ->", dir);
