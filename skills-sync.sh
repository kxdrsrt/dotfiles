#!/bin/zsh
# Central skill sync: pull every skill source repo and link all skills into the global skill folders
# of Copilot and Claude Code, so no project needs its own copy.
# Usage: ~/skills-sync.sh [--no-pull]
set -eu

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

for entry in $SOURCES; do
  repo=${entry%%:*}
  [ "${1:-}" = "--no-pull" ] || git -C "$repo" pull --ff-only -q
done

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
exit 0
