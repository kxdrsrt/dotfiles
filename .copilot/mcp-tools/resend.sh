#!/usr/bin/env bash
# Resend-MCP (gefiltert). Nutzung: resend.sh <env-datei>   (Datei enthält RESEND_API_KEY)
# Key kommt nie aus dem Repo, nur aus der angegebenen, gitignorierten Env-Datei.
export PATH="/opt/homebrew/bin:$HOME/.local/bin:$PATH"
ENVF="${1:?Env-Datei fehlt}"
STUB="$HOME/.copilot/mcp-tools/mcp-stub.mjs"
[ -f "$ENVF" ] || exec node "$STUB" "Resend inaktiv: $ENVF fehlt."
set -a; . "$ENVF"; set +a
[ -n "${RESEND_API_KEY:-}" ] || exec node "$STUB" "Resend inaktiv: RESEND_API_KEY fehlt in $ENVF. Key eintragen und MCP-Server neu starten."
ALLOW="send-email,send-batch-emails,list-emails,get-email,cancel-email,list-domains,get-domain,create-domain,verify-domain,list-logs,get-log,list-contacts,create-contact,list-templates,get-template,list-received-emails,get-received-email"
# Voller Zugriff (alle 138 Tools, ca. 52k Tokens): RESEND_MCP_FULL=1 in der Env-Datei oder Umgebung setzen
if [ "${RESEND_MCP_FULL:-0}" = "1" ]; then exec npx -y resend-mcp; fi
# Mehr Tools freischalten: Namen kommagetrennt in RESEND_MCP_EXTRA (z. B. create-broadcast,send-broadcast)
[ -n "${RESEND_MCP_EXTRA:-}" ] && ALLOW="$ALLOW,$RESEND_MCP_EXTRA"
exec node "$HOME/.copilot/mcp-tools/mcp-filter.mjs" --allow "$ALLOW" -- npx -y resend-mcp
