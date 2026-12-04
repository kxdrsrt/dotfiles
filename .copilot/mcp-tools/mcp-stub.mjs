#!/usr/bin/env node
// Leerer MCP-Server (0 Tools) mit Hinweistext, damit VS Code keinen Fehler zeigt, solange ein Key/Kunde fehlt.
import { createInterface } from "node:readline";
const msg = process.argv.slice(2).join(" ") || "nicht konfiguriert";
const out = (o) => process.stdout.write(JSON.stringify(o) + "\n");
createInterface({ input: process.stdin }).on("line", (l) => {
  let m; try { m = JSON.parse(l); } catch { return; }
  if (m.id === undefined) return;
  if (m.method === "initialize") out({ jsonrpc: "2.0", id: m.id, result: { protocolVersion: m.params?.protocolVersion || "2025-03-26", capabilities: { tools: {} }, serverInfo: { name: "stub", version: "1.0.0" }, instructions: msg } });
  else if (m.method === "tools/list") out({ jsonrpc: "2.0", id: m.id, result: { tools: [] } });
  else out({ jsonrpc: "2.0", id: m.id, result: {} });
});
