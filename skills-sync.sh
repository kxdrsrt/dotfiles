#!/bin/zsh
# Central skill sync: pull every skill source repo and link all skills into the global skill folders
# of Copilot and Claude Code, so no project needs its own copy.
# Usage: ~/skills-sync.sh [--no-pull] [--all] [--notify]
#   (default)  pull only the repos listed in AUTO_PULL; fetch the others and just report new commits
#   --all      pull every repo (use after you looked at what changed in the others)
#   --no-pull  only relink, no network
#   --notify   show a macOS notification when something changed or failed (used by the launchd job)
# Scheduled by ~/.config/launchd/local.skills-sync.plist (daily + at login), log: ~/Library/Logs/skills-sync.log
set -eu

# Pulled automatically. Repos not listed here (third-party PRs get merged there) are only fetched and reported,
# so changed skill text/scripts are not applied before you had a chance to look: git -C <repo> log -p HEAD..@{u}
AUTO_PULL=(emilkowalski-skills higgsfield-skills)
NO_PULL=0; ALL=0; NOTIFY=0
for a in "$@"; do case $a in --no-pull) NO_PULL=1;; --all) ALL=1;; --notify) NOTIFY=1;; *) echo "unknown option: $a" >&2; exit 2;; esac; done
NOTES=()

TARGETS=(~/.copilot/skills ~/.claude/skills)
BACKUP=~/.cache/skills-sync-backup/$(date +%Y%m%d-%H%M%S)

# <repo>:<folder inside the repo that contains one subfolder per skill, "." for the repo root>
SOURCES=(
  ~/emilkowalski-skills:skills
  ~/apple-design-skill:skills
  ~/higgsfield-skills:.
)
# Emil's "apple-design" would clash with dickwu's apple-design, so it is installed as "emil-apple-design".
RENAME_FROM=emilkowalski-skills/skills/apple-design
RENAME_TO=emil-apple-design

link_skill() { # <source dir> <name>
  local src=$1 name=$2 t
  for t in $TARGETS; do
    mkdir -p "$t"
    if [ -e "$t/$name" ] && [ ! -L "$t/$name" ]; then
      mkdir -p "$BACKUP/${${t:h}:t}"; mv "$t/$name" "$BACKUP/${${t:h}:t}/$name"
    fi
    ln -sfn "$src" "$t/$name"
  done
}

if [ $NO_PULL = 0 ]; then
  for entry in $SOURCES; do
    repo=${entry%%:*}; rname=${repo:t}
    if [ $ALL = 1 ] || (( ${AUTO_PULL[(Ie)$rname]} )); then
      before=$(git -C "$repo" rev-parse HEAD)
      if git -C "$repo" pull --ff-only -q 2>/dev/null; then
        n=$(git -C "$repo" rev-list --count "$before..HEAD")
        [ "$n" -gt 0 ] && NOTES+=("$rname: $n new commit(s) applied")
      else
        NOTES+=("$rname: pull failed (offline, local changes or diverged)")
      fi
    elif git -C "$repo" fetch -q 2>/dev/null; then
      n=$(git -C "$repo" rev-list --count "HEAD..@{u}" 2>/dev/null || echo 0)
      [ "$n" -gt 0 ] && NOTES+=("$rname: $n new commit(s) waiting, NOT applied (review, then ~/skills-sync.sh --all)")
    else
      NOTES+=("$rname: fetch failed")
    fi
  done
fi

for entry in $SOURCES; do
  repo=${entry%%:*}; sub=${entry##*:}
  base=$repo; [ "$sub" = . ] || base=$repo/$sub
  for d in "$base"/*/(N); do
    d=${d%/}; name=${d:t}
    [ -f "$d/SKILL.md" ] || continue
    if [ "${d#$HOME/}" = "$RENAME_FROM" ]; then
      # A renamed copy is generated once into the first target, the others link to it.
      gen="${TARGETS[1]}/$RENAME_TO"
      [ -L "$gen" ] && rm "$gen"
      rm -rf "$gen"; cp -RL "$d" "$gen"
      sed -i '' "s/^name: $name\$/name: $RENAME_TO/" "$gen/SKILL.md"
      for t in ${TARGETS[2,-1]}; do mkdir -p "$t"; ln -sfn "$gen" "$t/$RENAME_TO"; done
    else
      link_skill "$d" "$name"
    fi
  done
done

# Drop links whose source disappeared (skill removed upstream).
for t in $TARGETS; do
  for l in "$t"/*(N@); do [ -e "$l" ] || { echo "removed dead link: $l"; rm "$l"; }; done
done

for t in $TARGETS; do echo "$t: $(ls "$t" | wc -l | tr -d ' ') skills"; done
[ -d "$BACKUP" ] && echo "replaced real folders were moved to $BACKUP"
if [ ${#NOTES} -gt 0 ]; then
  printf '%s\n' "${NOTES[@]}"
  [ $NOTIFY = 1 ] && osascript -e "display notification \"${(j:; :)NOTES}\" with title \"skills-sync\"" >/dev/null 2>&1
fi
exit 0
