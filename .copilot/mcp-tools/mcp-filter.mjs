#!/usr/bin/env node
// Stdio-MCP-Filter: startet einen MCP-Server als Kindprozess und reicht nur erlaubte Tools weiter.
// Nutzung: node mcp-filter.mjs --allow tool-a,tool-b -- <befehl> [args...]
// Spart Kontext bei Servern mit sehr vielen Tools (z. B. resend-mcp: 138 Tools).
import { spawn } from "node:child_process";
import { createInterface } from "node:readline";

const argv = process.argv.slice(2);
const sep = argv.indexOf("--");
const opts = argv.slice(0, sep);
const cmd = argv.slice(sep + 1);
const allowArg = opts[opts.indexOf("--allow") + 1] || "";
const allow = new Set(allowArg.split(",").map((s) => s.trim()).filter(Boolean));
if (sep < 0 || cmd.length === 0 || allow.size === 0) {
  console.error("Nutzung: mcp-filter.mjs --allow a,b -- <befehl> [args]");
  process.exit(2);
}

const child = spawn(cmd[0], cmd.slice(1), { stdio: ["pipe", "pipe", "inherit"], env: process.env });
child.on("exit", (c) => process.exit(c ?? 0));
const listIds = new Set();

createInterface({ input: process.stdin }).on("line", (line) => {
  let m;
  try { m = JSON.parse(line); } catch { child.stdin.write(line + "\n"); return; }
  if (m.method === "tools/list" && m.id !== undefined) listIds.add(JSON.stringify(m.id));
  if (m.method === "tools/call" && !allow.has(m.params?.name)) {
    process.stdout.write(JSON.stringify({ jsonrpc: "2.0", id: m.id, error: { code: -32601, message: `Tool '${m.params?.name}' ist durch mcp-filter gesperrt` } }) + "\n");
    return;
  }
  child.stdin.write(line + "\n");
});
process.stdin.on("end", () => child.stdin.end());

createInterface({ input: child.stdout }).on("line", (line) => {
  let m;
  try { m = JSON.parse(line); } catch { process.stdout.write(line + "\n"); return; }
  if (m.id !== undefined && listIds.has(JSON.stringify(m.id)) && m.result?.tools) {
    listIds.delete(JSON.stringify(m.id));
    m.result.tools = m.result.tools.filter((t) => allow.has(t.name));
  }
  process.stdout.write(JSON.stringify(m) + "\n");
});
