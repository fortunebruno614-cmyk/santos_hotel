// One-off: verify the grafted database still holds its data.
import pg from "pg";

const client = new pg.Client({
  host: "127.0.0.1",
  port: Number(process.argv[2] || 5499),
  user: "postgres",
  database: "postgres",
});
await client.connect();

const tables = await client.query(
  `select schemaname, tablename from pg_tables
   where schemaname not in ('pg_catalog','information_schema')
   order by schemaname, tablename`,
);
console.log("tables:", tables.rowCount);
for (const { schemaname, tablename } of tables.rows) {
  try {
    const r = await client.query(`select count(*)::int as n from ${schemaname}."${tablename}"`);
    console.log(`  ${schemaname}.${tablename} = ${r.rows[0].n}`);
  } catch (e) {
    console.log(`  ${schemaname}.${tablename} = ERROR ${e.message}`);
  }
}

const xid = await client.query("select pg_current_xact_id()::text as xid");
console.log("allocated xid:", xid.rows[0].xid);
const oid = await client.query("select oid::text as oid from pg_class limit 1");
console.log("sample oid:", oid.rows[0].oid);

await client.end();
