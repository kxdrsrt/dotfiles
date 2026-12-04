#!/usr/bin/env bash
# Starts the Tailscale MCP server (https://github.com/tailscale-mcp/tailscale-mcp, Apache-2.0) with the
# credentials from an .env file, so no secret ever sits in the MCP config. The version is pinned on purpose:
# review the release notes before bumping it.
set -euo pipefail

ENV_FILE="${TAILSCALE_MCP_ENV_FILE:-/Volumes/SSK Ventoy/0 SECRETS/0 ENVS/tailscale.env}"
VERSION="2.1.0"

if [ -f "$ENV_FILE" ]; then
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in ''|'#'*) continue ;; *=*) ;; *) continue ;; esac
    key="${line%%=*}"; val="${line#*=}"
    key="$(printf '%s' "$key" | tr -d '[:space:]')"
    val="$(printf '%s' "$val" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/^"//' -e 's/"$//')"
    case "$key" in
      TAILSCALE_API_KEY|TAILSCALE_OAUTH_CLIENT_ID|TAILSCALE_OAUTH_CLIENT_SECRET|TAILSCALE_TAILNET|\
      TAILSCALE_MCP_ALLOW_WRITE|TAILSCALE_MCP_ALLOW_DESTRUCTIVE|TAILSCALE_MCP_PRESET)
        [ -z "$val" ] || export "$key=$val" ;;
    esac
  done < "$ENV_FILE"
else
  echo "tailscale-mcp: $ENV_FILE not found (is the stick plugged in?), starting without a credential." >&2
fi

# The OAuth client is the permanent credential; the server would otherwise prefer the expiring token.
if [ -n "${TAILSCALE_OAUTH_CLIENT_ID:-}" ] && [ -n "${TAILSCALE_OAUTH_CLIENT_SECRET:-}" ]; then
  unset TAILSCALE_API_KEY
fi

exec npx -y "@tailscale-mcp/tailscale-mcp@$VERSION" "$@"
