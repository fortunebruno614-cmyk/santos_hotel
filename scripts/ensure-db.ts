import "./load-env";

import { spawn } from "node:child_process";
import { closeSync, existsSync, openSync } from "node:fs";
import { createRequire } from "node:module";
import { createConnection } from "node:net";
import path from "node:path";

/**
 * Dev database bootstrap (wired to `predev`, so `npm run dev` runs it first).
 *
 * The app expects Postgres at DATABASE_URL. The committed baseline points at
 * 127.0.0.1:5432, which is either `docker compose up -d` or — on machines
 * without Docker — the PGlite wire-protocol server (`npm run db:pglite`).
 * Neither is started by `next dev`, so a cold machine used to render every
 * public page as `PrismaClientKnownRequestError: Can't reach database server
 * at 127.0.0.1:5432`, thrown by the root layout's `getDefaultHotel()` query.
 *
 * Rules:
 *  - DATABASE_URL missing or non-local: do nothing (managed/external database).
 *  - Port already accepting connections: do nothing (Docker or a manual server).
 *  - Local port closed: start pglite-server detached on that port, wait until
 *    it accepts connections, then exit so `next dev` can take the foreground.
 *
 * The detached server keeps running across `next dev` restarts, which is what
 * PGlite wants: one process owns the data directory at a time. Logs go to
 * `.pglite-server.log` / `.pglite-server.err.log` (git-ignored).
 *
 * Escape hatch: SKIP_DB_BOOTSTRAP=1.
 */

const DATA_DIR = process.env.PGLITE_DATA_DIR?.trim() || ".pglite-data";
const LOG_FILE = ".pglite-server.log";
const ERR_LOG_FILE = ".pglite-server.err.log";
const LOCAL_HOSTS = new Set(["127.0.0.1", "localhost", "::1", "0.0.0.0"]);

function isPortOpen(host: string, port: number, timeoutMs = 800): Promise<boolean> {
  return new Promise((resolve) => {
    const socket = createConnection({ host, port });
    const finish = (open: boolean) => {
      socket.removeAllListeners();
      socket.destroy();
      resolve(open);
    };
    socket.setTimeout(timeoutMs);
    socket.once("connect", () => finish(true));
    socket.once("timeout", () => finish(false));
    socket.once("error", () => finish(false));
  });
}

/** `localhost` may resolve to ::1 while pglite-server binds IPv4 only. */
async function isDatabaseUp(host: string, port: number): Promise<boolean> {
  if (await isPortOpen(host, port)) return true;
  if (host !== "localhost") return false;
  return isPortOpen("127.0.0.1", port);
}

function resolvePgliteServer(): string {
  // The package only exports its root entry, so walk from `dist/index.cjs`
  // (createRequire resolves the `require` condition) to the bin script.
  const require = createRequire(import.meta.url);
  const entry = require.resolve("@electric-sql/pglite-socket");
  return path.join(path.dirname(entry), "scripts", "server.js");
}

async function main() {
  if (process.env.SKIP_DB_BOOTSTRAP === "1") {
    console.log("ensure-db: skipped (SKIP_DB_BOOTSTRAP=1)");
    return;
  }

  const raw = process.env.DATABASE_URL;
  if (!raw) {
    console.error("ensure-db: DATABASE_URL is not set. Copy .env.example to .env.");
    process.exitCode = 1;
    return;
  }

  let url: URL;
  try {
    url = new URL(raw);
  } catch {
    console.error("ensure-db: DATABASE_URL is not a valid URL.");
    process.exitCode = 1;
    return;
  }

  const host = url.hostname.replace(/^\[|\]$/g, "");
  const port = Number(url.port || 5432);

  if (!LOCAL_HOSTS.has(host)) {
    console.log(`ensure-db: ${host}:${port} is not local; leaving it to the environment.`);
    return;
  }

  if (await isDatabaseUp(host, port)) {
    console.log(`ensure-db: database already listening on ${host}:${port}.`);
    return;
  }

  const dataDir = path.resolve(process.cwd(), DATA_DIR);
  const freshDataDir = !existsSync(dataDir);
  const serverScript = resolvePgliteServer();
  const outFd = openSync(path.resolve(process.cwd(), LOG_FILE), "a");
  const errFd = openSync(path.resolve(process.cwd(), ERR_LOG_FILE), "a");

  console.log(`ensure-db: starting PGlite dev database on ${host}:${port} (${DATA_DIR})...`);

  // Spawn Node directly rather than the `.bin` shim: on Windows spawning a
  // `.cmd` without a shell fails, and this avoids the shell entirely.
  const child = spawn(
    process.execPath,
    [serverScript, "-d", dataDir, "-p", String(port), "-m", "128"],
    {
      cwd: process.cwd(),
      detached: true,
      stdio: ["ignore", outFd, errFd],
      windowsHide: true,
    },
  );
  child.unref();
  closeSync(outFd);
  closeSync(errFd);

  const deadline = Date.now() + 60_000;
  while (Date.now() < deadline) {
    if (await isDatabaseUp(host, port)) {
      console.log(`ensure-db: database ready at ${host}:${port}.`);
      if (freshDataDir) {
        console.log(
          "ensure-db: this was a fresh data directory — run `npm run db:migrate` (and `npm run db:seed`) once.",
        );
      }
      return;
    }
    await new Promise((resolve) => setTimeout(resolve, 500));
  }

  console.error(
    `ensure-db: PGlite did not accept connections on ${host}:${port} within 60s. ` +
      `See ${ERR_LOG_FILE}. If ${DATA_DIR} is corrupt, move it aside and re-run ` +
      "`npm run db:migrate && npm run db:seed`.",
  );
  process.exitCode = 1;
}

main().catch((error) => {
  console.error("ensure-db failed:", error);
  process.exitCode = 1;
});
