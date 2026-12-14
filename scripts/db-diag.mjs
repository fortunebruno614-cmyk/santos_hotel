import pg from "pg";

const port = Number(process.argv[2] || 5499);
const dbname = process.argv[3] || "postgres";

const c = new pg.Client({ host: "127.0.0.1", port, user: "postgres", database: dbname });
await c.connect();

const show = async (label, sql) => {
  try {
    const r = await c.query(sql);
    console.log(label, JSON.stringify(r.rows));
  } catch (e) {
    console.log(label, "ERROR:", e.message);
  }
};

await show("current db:", "select current_database() as db, current_user as u");
await show("databases:", "select datname, oid from pg_database order by oid");
await show("pg_class count:", "select count(*)::int as n from pg_class");
await show("schemas:", "select nspname from pg_namespace order by oid");
await show(
  "user tables:",
  "select n.nspname, c.relname from pg_class c join pg_namespace n on n.oid = c.relnamespace where c.relkind in ('r','v','m') and n.nspname not in ('pg_catalog','information_schema') order by 1,2",
);
await show(
  "sample rels:",
  "select relname, relfilenode from pg_class where relkind = 'r' order by oid limit 15",
);

await c.end();
