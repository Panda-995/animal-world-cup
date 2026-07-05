import { spawn } from "node:child_process";

const WEB_PORT = String(process.env.WEB_PORT || process.env.PORT || 13000);
const ENABLE_LAN_RELAY = process.env.ENABLE_LAN_RELAY !== "false";

const children = new Set();
let shuttingDown = false;

function prefix(name, stream, chunk) {
  for (const line of String(chunk).split(/\r?\n/)) {
    if (line) stream.write(`[${name}] ${line}\n`);
  }
}

function run(name, command, args) {
  const child = spawn(command, args, {
    stdio: ["ignore", "pipe", "pipe"],
    env: process.env,
  });
  children.add(child);
  child.stdout.on("data", (chunk) => prefix(name, process.stdout, chunk));
  child.stderr.on("data", (chunk) => prefix(name, process.stderr, chunk));
  child.on("exit", (code, signal) => {
    children.delete(child);
    if (shuttingDown) return;
    const status = signal || code || 0;
    console.error(`[${name}] exited (${status})`);
    shutdown(code || 1);
  });
  return child;
}

function shutdown(code = 0) {
  if (shuttingDown) return;
  shuttingDown = true;
  for (const child of children) {
    try {
      child.kill("SIGTERM");
    } catch {}
  }
  setTimeout(() => {
    for (const child of children) {
      try {
        child.kill("SIGKILL");
      } catch {}
    }
    process.exit(code);
  }, 5000).unref();
}

process.on("SIGINT", () => shutdown(0));
process.on("SIGTERM", () => shutdown(0));

if (ENABLE_LAN_RELAY) {
  run("lan", "node", ["script/lan-server.mjs"]);
}

run("next", "node", [
  "node_modules/next/dist/bin/next",
  "start",
  "-p",
  WEB_PORT,
  "-H",
  "0.0.0.0",
]);
