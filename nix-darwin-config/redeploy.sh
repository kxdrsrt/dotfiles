#!/bin/bash

# Exit on any error or failed pipe segment
set -eo pipefail

trap 'echo "❌ Rebuild failed at line $LINENO. Check the output above for details." >&2' ERR

# --- PRIVILEGE CHECK ---
if [ "$(id -u)" -eq 0 ]; then
    echo "❌ Do not run this script as root or with sudo." >&2
    echo "   Run it as your regular user account: ./redeploy.sh" >&2
    exit 1
fi

# --- CONFIGURATION ---
FLAKE_DIR="$HOME/nix-darwin-config"
# Usage: ./redeploy.sh [hostname] [--update]
#   hostname  optional, e.g. iMac; default is the local hostname (must match a flake key)
#   --update  also update all flake inputs (flake.lock) before rebuilding
TARGET_CONFIG=""
UPDATE_INPUTS=0
for arg in "$@"; do
    case "$arg" in
        -u|--update) UPDATE_INPUTS=1 ;;
        *) TARGET_CONFIG="$arg" ;;
    esac
done
TARGET_CONFIG="${TARGET_CONFIG:-$(/usr/sbin/scutil --get LocalHostName)}"

cd "$FLAKE_DIR" || exit 1

if [ "$UPDATE_INPUTS" -eq 1 ]; then
    echo "🔒 Updating all flake inputs..."
    nix flake update
fi

# Make new untracked files visible to the Nix evaluator without fully staging them
echo "🔍 Making new files visible to Nix..."
git add -N .

# darwin-rebuild uses the nix-darwin version pinned in flake.lock (unlike `nix run nix-darwin`)
echo "❄️  Rebuilding nix-darwin..."
echo "   Host: $TARGET_CONFIG"
sudo -H env PATH="$PATH:/nix/var/nix/profiles/system/sw/bin:/nix/var/nix/profiles/default/bin" \
  darwin-rebuild switch --flake .#"$TARGET_CONFIG"

echo "🔓 Removing quarantine flags from installed apps..."
# Per-app loop so a single failure cannot abort the rest; covers system and
# user app folders. nix-darwin's activation already does this after Homebrew —
# this is a belt-and-suspenders pass for anything installed outside activation.
for appsDir in /Applications /Applications/Utilities "$HOME/Applications"; do
    [ -d "$appsDir" ] || continue
    for app in "$appsDir"/*.app; do
        [ -e "$app" ] || continue
        sudo xattr -dr com.apple.quarantine "$app" 2>/dev/null || true
    done
done

echo "✅ Rebuild successful!"
echo "ℹ️  Changes are active, but NOT committed. Use 'git commit' when ready."
