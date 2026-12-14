// One-off: search heap files for known relation names to locate the app catalog.
import { readFileSync, readdirSync, statSync } from "node:fs";

const dir = process.argv[2] || ".pglite-data/base/5";
const needle = process.argv[3] || "_prisma_migrations";
const buf = Buffer.from(needle, "utf8");

let hits = 0;
for (const name of readdirSync(dir)) {
  const p = `${dir}/${name}`;
  if (!statSync(p).isFile()) continue;
  const b = readFileSync(p);
  if (b.indexOf(buf) >= 0) {
    console.log("HIT", name, b.length);
    hits++;
  }
}
console.log(`searched ${readdirSync(dir).length} entries for "${needle}" -> ${hits} hits`);
